/// EmergencyScreen — real SOS call (url_launcher) + live GPS (geolocator).
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:geolocator/geolocator.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/glass_app_bar.dart';

class EmergencyScreen extends StatefulWidget {
  const EmergencyScreen({super.key});

  @override
  State<EmergencyScreen> createState() => _EmergencyScreenState();
}

class _EmergencyScreenState extends State<EmergencyScreen> {
  Position? _position;
  bool _locating = false;
  bool _sosHeld = false;

  @override
  void initState() {
    super.initState();
    _getLocation();
  }

  // ── GPS location ───────────────────────────────────────────────────────────

  Future<void> _getLocation() async {
    setState(() => _locating = true);
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (mounted) setState(() => _locating = false);
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          if (mounted) setState(() => _locating = false);
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        if (mounted) setState(() => _locating = false);
        return;
      }

      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 10),
        ),
      );
      if (mounted) {
        setState(() {
          _position = pos;
          _locating = false;
        });
      }
    } catch (e) {
      debugPrint('[Emergency] getLocation error: $e');
      if (mounted) setState(() => _locating = false);
    }
  }

  // ── Emergency calls ────────────────────────────────────────────────────────

  Future<void> _callNumber(String number) async {
    final uri = Uri(scheme: 'tel', path: number);
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri);
      } else {
        _showCallError(number);
      }
    } catch (e) {
      debugPrint('[Emergency] call error: $e');
      _showCallError(number);
    }
  }

  void _showCallError(String number) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Cannot make call. Dial $number manually.'),
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.error,
        action: SnackBarAction(
          label: 'Copy',
          textColor: Colors.white,
          onPressed: () =>
              Clipboard.setData(ClipboardData(text: number)),
        ),
      ),
    );
  }

  // ── Share location ─────────────────────────────────────────────────────────

  Future<void> _shareLocation() async {
    if (_position == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Location not available yet. Please wait.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    final lat = _position!.latitude.toStringAsFixed(6);
    final lng = _position!.longitude.toStringAsFixed(6);
    final mapsUrl =
        'https://maps.google.com/?q=$lat,$lng';
    final waUri =
        Uri.parse('https://wa.me/?text=🚨 EMERGENCY! I need help. '
            'My location: $mapsUrl');

    try {
      if (await canLaunchUrl(waUri)) {
        await launchUrl(waUri, mode: LaunchMode.externalApplication);
      } else {
        // Fallback: copy to clipboard
        await Clipboard.setData(ClipboardData(text: mapsUrl));
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Location link copied to clipboard!'),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      }
    } catch (e) {
      debugPrint('[Emergency] shareLocation error: $e');
    }
  }

  String get _locationText {
    if (_locating) return 'Getting location…';
    if (_position == null) return 'Location unavailable';
    final lat = _position!.latitude.toStringAsFixed(4);
    final lng = _position!.longitude.toStringAsFixed(4);
    return '$lat° N, $lng° E';
  }

  // ── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: GlassAppBar(
        title: 'Emergency Hub',
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => context.pop(),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const SizedBox(height: 16),

            // ── SOS Button ─────────────────────────────────────────────────
            Text(
              'Hold for 2 seconds to call ambulance',
              style: AppTypography.bodySmall
                  .copyWith(color: AppColors.secondary),
            ),
            const SizedBox(height: 20),
            Center(
              child: GestureDetector(
                onLongPressStart: (_) {
                  setState(() => _sosHeld = true);
                  HapticFeedback.heavyImpact();
                },
                onLongPressEnd: (_) {
                  setState(() => _sosHeld = false);
                  _callNumber('108'); // India ambulance
                },
                onLongPressCancel: () {
                  setState(() => _sosHeld = false);
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: _sosHeld ? 180 : 160,
                  height: _sosHeld ? 180 : 160,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _sosHeld
                        ? AppColors.error
                        : AppColors.errorContainer,
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.error.withAlpha(
                            _sosHeld ? 120 : 60),
                        blurRadius: _sosHeld ? 48 : 32,
                        spreadRadius: _sosHeld ? 12 : 8,
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.sos_rounded,
                          size: 56,
                          color: _sosHeld
                              ? AppColors.white
                              : AppColors.error),
                      const SizedBox(height: 8),
                      Text(
                        _sosHeld ? 'Calling 108…' : 'Hold to Call',
                        style: AppTypography.labelMedium.copyWith(
                          color: _sosHeld
                              ? AppColors.white
                              : AppColors.error,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 32),

            // ── Location card ──────────────────────────────────────────────
            AppCard(
              child: Row(children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.tertiary.withAlpha(20),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: _locating
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.tertiary),
                        )
                      : const Icon(Icons.location_on_rounded,
                          color: AppColors.tertiary, size: 22),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Your Location',
                          style: AppTypography.titleSmall),
                      const SizedBox(height: 2),
                      Text(_locationText,
                          style: AppTypography.bodySmall),
                    ],
                  ),
                ),
                if (_position != null)
                  IconButton(
                    icon: const Icon(Icons.share_rounded,
                        color: AppColors.primary, size: 22),
                    tooltip: 'Share location',
                    onPressed: _shareLocation,
                  ),
                IconButton(
                  icon: const Icon(Icons.refresh_rounded,
                      color: AppColors.secondary, size: 22),
                  tooltip: 'Refresh location',
                  onPressed: _getLocation,
                ),
              ]),
            ),
            const SizedBox(height: 16),

            // ── Quick call buttons ─────────────────────────────────────────
            Row(children: [
              Expanded(
                child: _EmergencyBtn(
                  icon: Icons.local_hospital_rounded,
                  label: 'Ambulance',
                  subtitle: '108',
                  color: AppColors.error,
                  onTap: () => _callNumber('108'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _EmergencyBtn(
                  icon: Icons.local_police_rounded,
                  label: 'Police',
                  subtitle: '100',
                  color: const Color(0xFF1565C0),
                  onTap: () => _callNumber('100'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _EmergencyBtn(
                  icon: Icons.fire_truck_rounded,
                  label: 'Fire',
                  subtitle: '101',
                  color: const Color(0xFFE65100),
                  onTap: () => _callNumber('101'),
                ),
              ),
            ]),
            const SizedBox(height: 16),

            // ── Helpline numbers ───────────────────────────────────────────
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('National Helplines',
                      style: AppTypography.titleSmall),
                  const SizedBox(height: 12),
                  ...[
                    ('NIMHANS Mental Health', '080-46110007'),
                    ('Women Helpline', '1091'),
                    ('Child Helpline', '1098'),
                    ('National Emergency', '112'),
                  ].map((h) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: GestureDetector(
                          onTap: () => _callNumber(h.$2),
                          child: Row(children: [
                            const Icon(Icons.phone_rounded,
                                color: AppColors.primary, size: 16),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(h.$1,
                                  style: AppTypography.bodyMedium),
                            ),
                            Text(h.$2,
                                style: AppTypography.labelMedium
                                    .copyWith(color: AppColors.primary,
                                        fontWeight: FontWeight.w600)),
                          ]),
                        ),
                      )),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // ── Share location button ──────────────────────────────────────
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                icon: const Icon(Icons.share_location_rounded),
                label: const Text('Share My Location via WhatsApp'),
                onPressed: _shareLocation,
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  side: const BorderSide(color: AppColors.primary),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

// ── Emergency button tile ──────────────────────────────────────────────────────

class _EmergencyBtn extends StatelessWidget {
  const _EmergencyBtn({
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });
  final IconData icon;
  final String label, subtitle;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AppCard(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
        child: Column(children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withAlpha(20),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 28),
          ),
          const SizedBox(height: 8),
          Text(label,
              style: AppTypography.labelMedium,
              textAlign: TextAlign.center),
          Text(subtitle,
              style: AppTypography.labelSmall
                  .copyWith(color: color, fontWeight: FontWeight.w700)),
        ]),
      ),
    );
  }
}
