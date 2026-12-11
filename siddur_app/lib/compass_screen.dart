import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_compass/flutter_compass.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_theme.dart';

class CompassCity {
  final String name;
  final double lat;
  final double lon;

  const CompassCity(this.name, this.lat, this.lon);
}

class CompassScreen extends StatefulWidget {
  const CompassScreen({super.key});

  @override
  State<CompassScreen> createState() => _CompassScreenState();
}

class _CompassScreenState extends State<CompassScreen> with SingleTickerProviderStateMixin {
  static const Color _primaryColor = AppTheme.inkPrimary;
  static const Color _goldColor = AppTheme.accentLeather;
  static const double _jerusalemLat = 31.7781;
  static const double _jerusalemLon = 35.2353;
  static const double _hq770Lat = 40.6690;
  static const double _hq770Lon = -73.9429;

  static const List<CompassCity> _fallbackCities = [
    CompassCity('תל אביב', 32.0853, 34.7818),
    CompassCity('כפר חב"ד', 31.9922, 34.8511),
    CompassCity('חיפה', 32.7940, 34.9896),
    CompassCity('צפת', 32.9646, 35.4960),
    CompassCity('באר שבע', 31.2530, 34.7915),
    CompassCity('ביתר עילית', 31.6989, 35.1157),
    CompassCity('מודיעין עילית', 31.9322, 35.0439),
    CompassCity('אילת', 29.5577, 34.9519),
    CompassCity('ירושלים (שכונות)', 31.7683, 35.2137),
    CompassCity('ניו יורק / 770', 40.6782, -73.9442),
    CompassCity('לונדון', 51.5074, -0.1278),
    CompassCity('פריז', 48.8566, 2.3522),
    CompassCity('מיאמי', 25.7617, -80.1918),
  ];

  StreamSubscription<CompassEvent>? _compassSubscription;
  Timer? _sensorTimeoutTimer;

  double? _smoothedHeading;
  double? _accuracy;
  bool _compassUnsupported = false;
  bool _receivedCompassEvent = false;
  bool _manualSimMode = false;
  double _manualHeading = 0.0;

  double? _userLat;
  double? _userLon;
  String _locationLabel = 'מאתר מיקום...';
  bool _isLocating = true;
  bool _usingManualCity = false;
  bool _wasAlignedLastTick = false;

  @override
  void initState() {
    super.initState();
    _initCompassAndLocation();
  }

  Future<void> _initCompassAndLocation() async {
    // 1. ראשית טוענים עיר שמורה למקרה של עיכוב GPS
    await _loadSavedFallbackLocation();

    // 2. מאתרים מיקום / מבקשים הרשאה (נדרש ב-iOS לפני trueHeading)
    await _determinePosition();

    // 3. מתחילים להאזין לחיישן המצפן רק אם הזרם זמין
    if (!mounted) return;
    _startCompassListener();
  }

  Future<void> _loadSavedFallbackLocation() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final lat = prefs.getDouble('compass_last_lat');
      final lon = prefs.getDouble('compass_last_lon');
      final label = prefs.getString('compass_last_label');
      if (lat != null && lon != null && mounted && _userLat == null) {
        setState(() {
          _userLat = lat;
          _userLon = lon;
          _locationLabel = label ?? 'מיקום אחרון';
        });
      }
    } catch (_) {}
  }

  Future<void> _saveFallbackLocation(double lat, double lon, String label) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setDouble('compass_last_lat', lat);
      await prefs.setDouble('compass_last_lon', lon);
      await prefs.setString('compass_last_label', label);
    } catch (_) {}
  }

  Future<void> _determinePosition() async {
    if (mounted) setState(() => _isLocating = true);
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        _applyFallbackCity('שירותי המיקום כבויים — מציג לפי כפר חב"ד', _fallbackCities[1]);
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        _applyFallbackCity('אין הרשאת מיקום — בחר עיר ידנית', _fallbackCities[1]);
        return;
      }

      // מנסים מיקום אחרון ידוע לתגובה מיידית
      final lastKnown = await Geolocator.getLastKnownPosition();
      if (lastKnown != null && mounted) {
        setState(() {
          _userLat = lastKnown.latitude;
          _userLon = lastKnown.longitude;
          _locationLabel = 'מיקום GPS (${lastKnown.latitude.toStringAsFixed(2)}, ${lastKnown.longitude.toStringAsFixed(2)})';
          _usingManualCity = false;
        });
      }

      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
        ),
      ).timeout(const Duration(seconds: 8));

      if (!mounted) return;
      final label = 'GPS מדויק (${pos.latitude.toStringAsFixed(3)}, ${pos.longitude.toStringAsFixed(3)})';
      setState(() {
        _userLat = pos.latitude;
        _userLon = pos.longitude;
        _locationLabel = label;
        _usingManualCity = false;
        _isLocating = false;
      });
      await _saveFallbackLocation(pos.latitude, pos.longitude, label);
    } catch (_) {
      if (!mounted) return;
      if (_userLat == null) {
        _applyFallbackCity('לא נקלט GPS — ברירת מחדל: כפר חב"ד', _fallbackCities[1]);
      } else {
        setState(() => _isLocating = false);
      }
    }
  }

  void _applyFallbackCity(String reason, CompassCity city) {
    if (!mounted) return;
    setState(() {
      _userLat = city.lat;
      _userLon = city.lon;
      _locationLabel = reason;
      _usingManualCity = true;
      _isLocating = false;
    });
  }

  void _startCompassListener() {
    _compassSubscription?.cancel();
    _sensorTimeoutTimer?.cancel();

    final events = FlutterCompass.events;
    if (events == null) {
      if (mounted) {
        setState(() {
          _compassUnsupported = true;
          _manualSimMode = true;
        });
      }
      return;
    }

    _sensorTimeoutTimer = Timer(const Duration(seconds: 3), () {
      if (mounted && !_receivedCompassEvent) {
        setState(() {
          _compassUnsupported = true;
        });
      }
    });

    _compassSubscription = events.listen(
      (CompassEvent event) {
        if (!mounted) return;
        final raw = event.heading;
        if (raw == null) return;

        // נרמול לטווח 0..360 (באנדרואיד עשוי לחזור -180..180)
        final normalized = (raw % 360 + 360) % 360;
        final next = _smoothCircularHeading(_smoothedHeading, normalized, alpha: 0.25);

        setState(() {
          _receivedCompassEvent = true;
          _compassUnsupported = false;
          _smoothedHeading = next;
          _accuracy = event.accuracy;
        });

        _checkAlignmentFeedback(next);
      },
      onError: (_) {
        if (mounted) {
          setState(() => _compassUnsupported = true);
        }
      },
    );
  }

  double _smoothCircularHeading(double? prev, double target, {double alpha = 0.25}) {
    if (prev == null) return target;
    double diff = target - prev;
    while (diff > 180) {
      diff -= 360;
    }
    while (diff < -180) {
      diff += 360;
    }
    final res = prev + diff * alpha;
    return (res % 360 + 360) % 360;
  }

  void _checkAlignmentFeedback(double heading) {
    if (_userLat == null || _userLon == null) return;
    final jerBearing = _calculateBearing(_userLat!, _userLon!, _jerusalemLat, _jerusalemLon);
    double diff = (jerBearing - heading).abs();
    if (diff > 180) diff = 360 - diff;
    final aligned = diff <= 5.0;
    if (aligned && !_wasAlignedLastTick) {
      HapticFeedback.selectionClick();
    }
    _wasAlignedLastTick = aligned;
  }

  double _calculateBearing(double lat1, double lon1, double lat2, double lon2) {
    const rad = math.pi / 180.0;
    final phi1 = lat1 * rad;
    final phi2 = lat2 * rad;
    final dLambda = (lon2 - lon1) * rad;

    final y = math.sin(dLambda) * math.cos(phi2);
    final x = math.cos(phi1) * math.sin(phi2) -
        math.sin(phi1) * math.cos(phi2) * math.cos(dLambda);
    final theta = math.atan2(y, x);
    return ((theta * 180.0 / math.pi) + 360.0) % 360.0;
  }

  double _calculateDistanceKm(double lat1, double lon1, double lat2, double lon2) {
    const r = 6371.0;
    const rad = math.pi / 180.0;
    final dLat = (lat2 - lat1) * rad;
    final dLon = (lon2 - lon1) * rad;
    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(lat1 * rad) * math.cos(lat2 * rad) * math.sin(dLon / 2) * math.sin(dLon / 2);
    return r * 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
  }

  void _showManualCityPicker() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: const BoxDecoration(
          color: Color(0xFFFCFBF8),
          borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
        ),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2)),
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'בחירת עיר לחישוב כיוון התפילה',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: _primaryColor),
            ),
            const SizedBox(height: 10),
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: _fallbackCities.length,
                itemBuilder: (ctx, i) {
                  final city = _fallbackCities[i];
                  return ListTile(
                    leading: const Icon(Icons.location_city, color: _goldColor),
                    title: Text(city.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                    onTap: () {
                      Navigator.pop(ctx);
                      _applyFallbackCity('עיר נבחרת: ${city.name}', city);
                      _saveFallbackLocation(city.lat, city.lon, 'עיר נבחרת: ${city.name}');
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _cardinalDirectionHeb(double deg) {
    const dirs = ['צפון', 'צפון-מזרח', 'מזרח', 'דרום-מזרח', 'דרום', 'דרום-מערב', 'מערב', 'צפון-מערב'];
    final idx = (((deg + 22.5) % 360) ~/ 45).clamp(0, 7);
    return dirs[idx];
  }

  @override
  void dispose() {
    _compassSubscription?.cancel();
    _sensorTimeoutTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final activeHeading = _manualSimMode ? _manualHeading : (_smoothedHeading ?? 0.0);
    final hasLocation = _userLat != null && _userLon != null;

    final jerBearing = hasLocation
        ? _calculateBearing(_userLat!, _userLon!, _jerusalemLat, _jerusalemLon)
        : 90.0;
    final hqBearing = hasLocation
        ? _calculateBearing(_userLat!, _userLon!, _hq770Lat, _hq770Lon)
        : 295.0;

    final jerDistance = hasLocation
        ? _calculateDistanceKm(_userLat!, _userLon!, _jerusalemLat, _jerusalemLon)
        : 0.0;
    final hqDistance = hasLocation
        ? _calculateDistanceKm(_userLat!, _userLon!, _hq770Lat, _hq770Lon)
        : 0.0;

    double diffJer = (jerBearing - activeHeading).abs();
    if (diffJer > 180) diffJer = 360 - diffJer;
    final bool isAligned = !_compassUnsupported && hasLocation && diffJer <= 5.0;

    final bool lowAccuracy = _accuracy != null && _accuracy! > 20;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppTheme.bgParchment,
        appBar: AppBar(
          backgroundColor: AppTheme.appBarParchment,
          foregroundColor: _primaryColor,
          title: const Text('מצפן תפילה — ירושלים ו-770', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: _primaryColor)),
          actions: [
            IconButton(
              icon: const Icon(Icons.location_city),
              tooltip: 'בחירת עיר ידנית',
              onPressed: _showManualCityPicker,
            ),
            IconButton(
              icon: const Icon(Icons.my_location),
              tooltip: 'אתר מיקום GPS מחדש',
              onPressed: _determinePosition,
            ),
          ],
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
          child: Column(
            children: [
              // סרגל מיקום נוכחי + לחצן החלפת עיר
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFE5DFD3)),
                ),
                child: Row(
                  children: [
                    Icon(
                      _isLocating
                          ? Icons.gps_not_fixed
                          : _usingManualCity
                              ? Icons.location_city
                              : Icons.gps_fixed,
                      color: _usingManualCity ? _goldColor : _primaryColor,
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _locationLabel,
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: _primaryColor),
                      ),
                    ),
                    TextButton(
                      onPressed: _showManualCityPicker,
                      child: const Text('החלף עיר', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
              ),

              if (_compassUnsupported || lowAccuracy) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: _compassUnsupported ? Colors.orange.shade50 : Colors.amber.shade50,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.orange.shade200),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.screen_rotation, color: Colors.deepOrange, size: 22),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _compassUnsupported
                              ? 'חיישן המצפן אינו זמין כרגע (למשל בסימולטור או ללא חיישן מגנטי). ניתן להשתמש בגלגלת למטה לבדיקת הזווית או להשוות לפי מצפן חיצוני לכיוון ${jerBearing.toStringAsFixed(0)}° (${_cardinalDirectionHeb(jerBearing)}).'
                              : 'דיוק החיישן נמוך — סובב את הטלפון בצורת ספרה 8 לכיול המצפן.',
                          style: const TextStyle(fontSize: 12, color: Colors.black87),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 16),

              // חיווי התאמה לירושלים
              AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                decoration: BoxDecoration(
                  color: isAligned ? Colors.green.shade700 : _primaryColor.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Text(
                  isAligned
                      ? 'מכוון כעת ישירות מול מקום המקדש בירושלים!'
                      : 'פנה ${jerBearing.toStringAsFixed(0)}° (${_cardinalDirectionHeb(jerBearing)}) לעבר ירושלים',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13.5,
                    color: isAligned ? Colors.white : _primaryColor,
                  ),
                ),
              ),

              const SizedBox(height: 18),

              // לוח המצפן המסתובב
              Center(
                child: SizedBox(
                  width: 300,
                  height: 300,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Transform.rotate(
                        angle: -activeHeading * (math.pi / 180.0),
                        child: CustomPaint(
                          size: const Size(290, 290),
                          painter: _CompassDialPainter(
                            jerusalemBearing: jerBearing,
                            hq770Bearing: hqBearing,
                            isAligned: isAligned,
                          ),
                        ),
                      ),
                      // חץ ייחוס קבוע של הטלפון כלפי מעלה
                      Align(
                        alignment: Alignment.topCenter,
                        child: Container(
                          width: 4,
                          height: 22,
                          decoration: BoxDecoration(
                            color: isAligned ? Colors.green.shade600 : Colors.redAccent,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ),
                      // תצוגה במרכז המצפן
                      Container(
                        width: 84,
                        height: 84,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(color: Colors.black.withValues(alpha: 0.08), blurRadius: 8),
                          ],
                          border: Border.all(
                            color: isAligned ? Colors.green.shade600 : _goldColor,
                            width: 2.5,
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              '${activeHeading.toStringAsFixed(0)}°',
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: _primaryColor,
                              ),
                            ),
                            Text(
                              _cardinalDirectionHeb(activeHeading),
                              style: TextStyle(fontSize: 11, color: Colors.grey.shade700),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              if (_compassUnsupported || _manualSimMode) ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    const Text('בדיקת זווית ידנית:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                    Expanded(
                      child: SizedBox(
                        height: 48,
                        child: Slider(
                          value: _manualHeading,
                          min: 0,
                          max: 359,
                          activeColor: _goldColor,
                          onChanged: (v) => setState(() {
                            _manualSimMode = true;
                            _manualHeading = v;
                          }),
                        ),
                      ),
                    ),
                  ],
                ),
              ],

              const SizedBox(height: 16),

              // כרטיסיות ירושלים ו-770
              Row(
                children: [
                  Expanded(
                    child: _buildDirectionCard(
                      title: 'ירושלים (מקדש)',
                      bearingDeg: jerBearing,
                      distanceKm: jerDistance,
                      accent: _goldColor,
                      icon: Icons.mosque_outlined,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildDirectionCard(
                      title: '770 בית חיינו',
                      bearingDeg: hqBearing,
                      distanceKm: hqDistance,
                      accent: _primaryColor,
                      icon: Icons.synagogue_outlined,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDirectionCard({
    required String title,
    required double bearingDeg,
    required double distanceKm,
    required Color accent,
    required IconData icon,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: accent.withValues(alpha: 0.45)),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8, offset: const Offset(0, 3)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: accent, size: 19),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5, color: _primaryColor),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '${bearingDeg.toStringAsFixed(0)}° (${_cardinalDirectionHeb(bearingDeg)})',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: accent),
          ),
          const SizedBox(height: 2),
          Text(
            'מרחק: ${distanceKm.toStringAsFixed(0)} ק"מ',
            style: TextStyle(fontSize: 11.5, color: Colors.grey.shade600),
          ),
        ],
      ),
    );
  }
}

class _CompassDialPainter extends CustomPainter {
  final double jerusalemBearing;
  final double hq770Bearing;
  final bool isAligned;

  const _CompassDialPainter({
    required this.jerusalemBearing,
    required this.hq770Bearing,
    required this.isAligned,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 8;

    // רקע חוגה
    final bgPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, radius, bgPaint);

    final borderPaint = Paint()
      ..color = const Color(0xFFD6C5A3)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    canvas.drawCircle(center, radius, borderPaint);

    // שנתות
    for (int deg = 0; deg < 360; deg += 15) {
      final isMajor = deg % 90 == 0;
      final isMid = deg % 45 == 0;
      final rad = (deg - 90) * math.pi / 180.0;
      final outer = radius - 6;
      final inner = radius - (isMajor ? 18 : (isMid ? 14 : 10));
      final p1 = Offset(center.dx + outer * math.cos(rad), center.dy + outer * math.sin(rad));
      final p2 = Offset(center.dx + inner * math.cos(rad), center.dy + inner * math.sin(rad));
      final paint = Paint()
        ..color = isMajor ? AppTheme.inkPrimary : Colors.grey.shade400
        ..strokeWidth = isMajor ? 2.5 : 1.2;
      canvas.drawLine(p1, p2, paint);
    }

    // כיווני יסוד N E S W בעברית
    const cardinals = {0: 'צ', 90: 'מז', 180: 'ד', 270: 'מע'};
    for (final entry in cardinals.entries) {
      final rad = (entry.key - 90) * math.pi / 180.0;
      final rText = radius - 30;
      final pos = Offset(center.dx + rText * math.cos(rad), center.dy + rText * math.sin(rad));
      final tp = TextPainter(
        text: TextSpan(
          text: entry.value,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.bold,
            color: entry.key == 0 ? Colors.red.shade700 : AppTheme.inkPrimary,
          ),
        ),
        textDirection: TextDirection.rtl,
      )..layout();
      tp.paint(canvas, pos - Offset(tp.width / 2, tp.height / 2));
    }

    // מחוג משני ל-770
    _drawTargetRay(
      canvas: canvas,
      center: center,
      radius: radius * 0.72,
      bearingDeg: hq770Bearing,
      color: AppTheme.inkPrimary,
      strokeWidth: 4,
      label: '770',
    );

    // מחוג ראשי לירושלים (ברונזה / ירוק בעת כיוון מדויק)
    _drawTargetRay(
      canvas: canvas,
      center: center,
      radius: radius * 0.85,
      bearingDeg: jerusalemBearing,
      color: isAligned ? Colors.green.shade700 : AppTheme.accentLeather,
      strokeWidth: 6.5,
      label: 'ירושלים',
    );
  }

  void _drawTargetRay({
    required Canvas canvas,
    required Offset center,
    required double radius,
    required double bearingDeg,
    required Color color,
    required double strokeWidth,
    required String label,
  }) {
    final rad = (bearingDeg - 90) * math.pi / 180.0;
    final tip = Offset(center.dx + radius * math.cos(rad), center.dy + radius * math.sin(rad));

    final linePaint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(center, tip, linePaint);

    // ראש חץ
    final headSize = strokeWidth * 2.2;
    final angle1 = rad + math.pi * 0.82;
    final angle2 = rad - math.pi * 0.82;
    final path = Path()
      ..moveTo(tip.dx, tip.dy)
      ..lineTo(tip.dx + headSize * math.cos(angle1), tip.dy + headSize * math.sin(angle1))
      ..lineTo(tip.dx + headSize * math.cos(angle2), tip.dy + headSize * math.sin(angle2))
      ..close();
    canvas.drawPath(path, Paint()..color = color);

    final labelPos = Offset(
      center.dx + (radius * 0.62) * math.cos(rad),
      center.dy + (radius * 0.62) * math.sin(rad),
    );
    final tp = TextPainter(
      text: TextSpan(
        text: label,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.bold,
          color: color,
          backgroundColor: Colors.white.withValues(alpha: 0.85),
        ),
      ),
      textDirection: TextDirection.rtl,
    )..layout();
    tp.paint(canvas, labelPos - Offset(tp.width / 2, tp.height / 2));
  }

  @override
  bool shouldRepaint(covariant _CompassDialPainter oldDelegate) {
    return oldDelegate.jerusalemBearing != jerusalemBearing ||
        oldDelegate.hq770Bearing != hq770Bearing ||
        oldDelegate.isAligned != isAligned;
  }
}
