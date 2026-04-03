import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/glass_app_bar.dart';
import '../../core/widgets/gradient_button.dart';
import '../../core/widgets/metric_card.dart';
import '../../core/widgets/section_header.dart';

class HealthMonitoringScreen extends StatelessWidget {
  const HealthMonitoringScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: GlassAppBar(
        title: 'Health Monitoring',
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          SectionHeader(title: 'Current Readings'),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 1.0,
            children: [
              MetricCard(
                label: 'Blood Pressure',
                value: '120/80',
                unit: 'mmHg',
                icon: Icons.favorite_rounded,
                iconColor: AppColors.error,
                trend: 'Normal',
                trendPositive: true,
                onTap: () {},
              ),
              MetricCard(
                label: 'Blood Sugar',
                value: '95',
                unit: 'mg/dL',
                icon: Icons.water_drop_rounded,
                iconColor: AppColors.tertiary,
                trend: 'Normal',
                trendPositive: true,
                onTap: () {},
              ),
              MetricCard(
                label: 'Heart Rate',
                value: '72',
                unit: 'bpm',
                icon: Icons.monitor_heart_rounded,
                iconColor: AppColors.primary,
                trend: 'Normal',
                trendPositive: true,
                onTap: () {},
              ),
              MetricCard(
                label: 'SpO2',
                value: '98',
                unit: '%',
                icon: Icons.air_rounded,
                iconColor: const Color(0xFF006A60),
                trend: 'Good',
                trendPositive: true,
                onTap: () {},
              ),
            ],
          ),
          const SizedBox(height: 28),
          SectionHeader(title: 'Log Reading'),
          AppCard(
            child: Column(
              children: [
                GradientButton(
                  label: 'Add Blood Pressure',
                  icon: Icons.favorite_rounded,
                  onPressed: () {},
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () {},
                  icon: const Icon(Icons.water_drop_rounded),
                  label: const Text('Add Blood Sugar'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 52),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
