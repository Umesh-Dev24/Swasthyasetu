import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/chip_tag.dart';
import '../../core/widgets/glass_app_bar.dart';
import '../../core/widgets/section_header.dart';
import '../../core/widgets/swasthya_text_field.dart';

// ── Pharmacy data model ────────────────────────────────────────────────────────

class _Pharmacy {
  const _Pharmacy({
    required this.name,
    required this.distance,
    required this.address,
    required this.phone,
    required this.open,
    required this.openUntil,
    this.hasDelivery = false,
  });

  final String name;
  final String distance;
  final String address;
  final String phone;
  final bool open;
  final String openUntil;
  final bool hasDelivery;
}

const _pharmacies = [
  _Pharmacy(
    name: 'Apollo Pharmacy',
    distance: '0.3 km',
    address: '12, Main Road, Kukatpally',
    phone: '+91 98765 43210',
    open: true,
    openUntil: 'Open until 10:00 PM',
    hasDelivery: true,
  ),
  _Pharmacy(
    name: 'MedPlus Health Store',
    distance: '0.8 km',
    address: '7, Market Street, KPHB',
    phone: '+91 90000 12345',
    open: true,
    openUntil: 'Open until 9:00 PM',
    hasDelivery: false,
  ),
  _Pharmacy(
    name: 'Village Medical Store',
    distance: '1.2 km',
    address: 'Gandhi Nagar, Block B',
    phone: '+91 94400 67890',
    open: false,
    openUntil: 'Opens at 9:00 AM',
    hasDelivery: false,
  ),
  _Pharmacy(
    name: 'Wellness Forever',
    distance: '1.8 km',
    address: 'Near Bus Stand, NH-65',
    phone: '+91 88800 55555',
    open: true,
    openUntil: 'Open 24 hours',
    hasDelivery: true,
  ),
];

// ── Screen ─────────────────────────────────────────────────────────────────────

class MedicineAvailabilityScreen extends StatefulWidget {
  const MedicineAvailabilityScreen({super.key});

  @override
  State<MedicineAvailabilityScreen> createState() =>
      _MedicineAvailabilityScreenState();
}

class _MedicineAvailabilityScreenState
    extends State<MedicineAvailabilityScreen> {
  String _query = '';

  List<_Pharmacy> get _filtered {
    if (_query.isEmpty) return _pharmacies;
    final q = _query.toLowerCase();
    return _pharmacies
        .where((p) =>
            p.name.toLowerCase().contains(q) ||
            p.address.toLowerCase().contains(q))
        .toList();
  }

  // ── Call intent (launch phone dialler) ────────────────────────────────────
  void _callPharmacy(String phone) {
    // TODO(production): use url_launcher → launchUrl(Uri.parse('tel:$phone'))
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Calling $phone…'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  // ── Directions intent (launch maps) ───────────────────────────────────────
  void _openDirections(_Pharmacy p) {
    // TODO(production): use url_launcher →
    //   launchUrl(Uri.parse('https://maps.google.com/?q=${p.address}'))
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Opening directions to ${p.name}…'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: GlassAppBar(
        title: 'Nearby Pharmacies',
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          // ── Search ────────────────────────────────────────────────────────
          SwasthyaTextField(
            hint: 'Search medicine or pharmacy…',
            prefixIcon: const Icon(Icons.search_rounded,
                color: AppColors.secondary, size: 20),
            onChanged: (v) => setState(() => _query = v),
          ),
          const SizedBox(height: 12),

          // ── Quick filters ─────────────────────────────────────────────────
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _FilterChip(label: 'Open Now', icon: Icons.access_time_rounded),
                const SizedBox(width: 8),
                _FilterChip(
                    label: 'Home Delivery', icon: Icons.delivery_dining_rounded),
                const SizedBox(width: 8),
                _FilterChip(
                    label: 'Nearest First', icon: Icons.near_me_rounded),
              ],
            ),
          ),
          const SizedBox(height: 20),

          SectionHeader(
              title:
                  '${_filtered.length} Pharmac${_filtered.length == 1 ? 'y' : 'ies'} Found'),

          if (_filtered.isEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 32),
                child: Text('No pharmacies match your search',
                    style: AppTypography.bodySmall),
              ),
            )
          else
            ..._filtered.map(
              (p) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _PharmacyCard(
                  pharmacy: p,
                  onCall: () => _callPharmacy(p.phone),
                  onDirections: () => _openDirections(p),
                ),
              ),
            ),

          // ── Can't find a medicine? ─────────────────────────────────────────
          const SizedBox(height: 8),
          AppCard(
            color: AppColors.primaryContainer.withAlpha(120),
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                const Icon(Icons.search_rounded,
                    color: AppColors.primary, size: 24),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text("Can't find your medicine?",
                          style: AppTypography.titleSmall),
                      const SizedBox(height: 2),
                      Text(
                          'Order online for home delivery',
                          style: AppTypography.bodySmall),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded,
                    color: AppColors.primary),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}

// ── Pharmacy card ──────────────────────────────────────────────────────────────

class _PharmacyCard extends StatelessWidget {
  const _PharmacyCard({
    required this.pharmacy,
    required this.onCall,
    required this.onDirections,
  });
  final _Pharmacy pharmacy;
  final VoidCallback onCall;
  final VoidCallback onDirections;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        children: [
          // Top row
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: pharmacy.open
                      ? AppColors.tertiary.withAlpha(20)
                      : AppColors.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.local_pharmacy_rounded,
                  color:
                      pharmacy.open ? AppColors.tertiary : AppColors.secondary,
                  size: 24,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(pharmacy.name, style: AppTypography.titleSmall),
                    const SizedBox(height: 2),
                    Text(
                      '${pharmacy.distance} · ${pharmacy.address}',
                      style: AppTypography.bodySmall,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  ChipTag(
                    label: pharmacy.open ? 'Open' : 'Closed',
                    variant: pharmacy.open
                        ? ChipTagVariant.tertiary
                        : ChipTagVariant.surface,
                  ),
                  if (pharmacy.hasDelivery) ...[
                    const SizedBox(height: 4),
                    ChipTag(
                      label: 'Delivery',
                      variant: ChipTagVariant.primary,
                      leadingIcon: Icons.delivery_dining_rounded,
                    ),
                  ],
                ],
              ),
            ],
          ),
          const SizedBox(height: 4),
          // Open hours
          Align(
            alignment: Alignment.centerLeft,
            child: Padding(
              padding: const EdgeInsets.only(left: 58),
              child: Text(
                pharmacy.openUntil,
                style: AppTypography.labelSmall.copyWith(
                  color: pharmacy.open
                      ? const Color(0xFF2E7D32)
                      : AppColors.error,
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          // Action buttons
          Row(
            children: [
              Expanded(
                child: _ActionButton(
                  icon: Icons.call_rounded,
                  label: 'Call',
                  onTap: onCall,
                  color: AppColors.tertiary,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _ActionButton(
                  icon: Icons.directions_rounded,
                  label: 'Directions',
                  onTap: onDirections,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
    required this.color,
  });
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: color.withAlpha(15),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withAlpha(40)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 16),
            const SizedBox(width: 6),
            Text(label,
                style: AppTypography.labelMedium.copyWith(color: color)),
          ],
        ),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({required this.label, required this.icon});
  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.outlineVariant),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppColors.secondary),
          const SizedBox(width: 6),
          Text(label,
              style: AppTypography.labelSmall
                  .copyWith(color: AppColors.onSurface)),
        ],
      ),
    );
  }
}
