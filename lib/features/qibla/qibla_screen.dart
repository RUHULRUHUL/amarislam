import 'dart:math';
import 'package:flutter/material.dart';
import 'package:amarislam/core/widgets/state_views.dart';
import 'package:amarislam/localization/locale_controller.dart';
import 'package:amarislam/theme/app_theme.dart';
import 'package:get/get.dart';
import 'package:amarislam/features/prayer/location_card.dart';
import 'package:amarislam/features/qibla/qibla_controller.dart';

class QiblaScreen extends StatefulWidget {
  const QiblaScreen({super.key});

  @override
  State<QiblaScreen> createState() => _QiblaScreenState();
}

class _QiblaScreenState extends State<QiblaScreen> {
  final QiblaController controller = Get.put(QiblaController());

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('qibla_finder'.tr)),
      body: Obx(() {
        if (controller.isLoading.value) return const LoadingView();
        return SafeArea(
          child: ListView(
            padding: const EdgeInsets.symmetric(vertical: 20),
            children: [
              _buildInfoCards(),
              const SizedBox(height: 16),
              _buildStatus(),
              const SizedBox(height: 16),
              // A compass is physical: it is never mirrored.
              Directionality(
                textDirection: TextDirection.ltr,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: _buildCompassView(),
                ),
              ),
              const SizedBox(height: 16),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 20),
                child: LocationCard(),
              ),
              const SizedBox(height: 8),
              _buildHelp(),
            ],
          ),
        );
      }),
    );
  }

  /// Aligned, turn left or right, calibrate, or no compass at all.
  Widget _buildStatus() {
    final colors = context.colors;
    final bearing = l10n.number(controller.bearing.toStringAsFixed(0));
    final turn = controller.turn;
    final String message;
    if (controller.noSensor.value) {
      message = 'qibla_no_sensor'.trParams({'degrees': bearing});
    } else if (turn == null) {
      message = 'qibla_waiting'.tr;
    } else if (controller.aligned) {
      message = 'qibla_aligned'.tr;
    } else {
      message = (turn > 0 ? 'qibla_turn_right' : 'qibla_turn_left').trParams({
        'degrees': l10n.number(turn.abs().round()),
      });
    }
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        children: [
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: controller.aligned ? colors.primary : colors.onSurface,
            ),
          ),
          if (controller.inaccurate.value)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                'qibla_inaccurate'.tr,
                textAlign: TextAlign.center,
                style: TextStyle(color: colors.error),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildHelp() => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 20),
    child: Column(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _HelperItem(icon: Icons.vibration, text: 'level_device'.tr),
            _HelperItem(
              icon: Icons.wifi_tethering_rounded,
              text: 'calibrate'.tr,
            ),
            _HelperItem(icon: Icons.info_outline_rounded, text: 'accuracy'.tr),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          'qibla_interference'.tr,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 12,
            color: context.colors.onSurfaceVariant,
          ),
        ),
      ],
    ),
  );

  Widget _buildInfoCards() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          _buildInfoItem(
            icon: Icons.explore_rounded,
            label: 'qibla_angle'.tr,
            value: '${l10n.number(controller.bearing.toStringAsFixed(1))}°',
          ),
          const SizedBox(width: 15),
          _buildInfoItem(
            icon: Icons.straighten_rounded,
            label: 'distance'.tr,
            value: 'km'.trParams({
              'value': l10n.number(controller.distanceKm.toStringAsFixed(0)),
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoItem({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Expanded(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(15),
          child: Column(
            children: [
              Icon(icon, color: context.colors.primary, size: 30),
              const SizedBox(height: 10),
              Text(
                label,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: context.colors.onSurfaceVariant,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                value,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCompassView() {
    // Without a sensor the dial stays north-up and shows the bearing.
    final heading = controller.heading.value ?? 0;
    final qiblaDirection = controller.bearing;

    final colors = context.colors;
    final cardinal = TextStyle(
      fontWeight: FontWeight.bold,
      color: colors.onSurface,
    );

    return Stack(
      alignment: Alignment.center,
      children: [
        // Outer glow
        Container(
          width: 300,
          height: 300,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: controller.aligned
                ? colors.primaryContainer
                : colors.surfaceContainer,
            boxShadow: [
              BoxShadow(
                color: colors.primary.withValues(alpha: 0.1),
                blurRadius: 30,
                spreadRadius: 10,
              ),
            ],
          ),
        ),

        // Compass Scale / Background
        Transform.rotate(
          angle: (heading * (pi / 180) * -1),
          child: Container(
            width: 260,
            height: 260,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: colors.outlineVariant, width: 2),
            ),
            child: Stack(
              children: List.generate(72, (index) {
                return Transform.rotate(
                  angle: (index * 5) * (pi / 180),
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: Container(
                      height: index % 2 == 0 ? 15 : 8,
                      width: 2,
                      color: index % 18 == 0
                          ? colors.primary
                          : colors.outlineVariant,
                    ),
                  ),
                );
              }),
            ),
          ),
        ),

        // Cardinal directions (Static or rotating? usually static relative to user, but here disc rotates)
        Transform.rotate(
          angle: (heading * (pi / 180) * -1),
          child: SizedBox(
            width: 220,
            height: 220,
            child: Stack(
              children: [
                Align(
                  alignment: Alignment.topCenter,
                  child: Text(
                    'north'.tr,
                    style: cardinal.copyWith(color: colors.error),
                  ),
                ),
                Align(
                  alignment: Alignment.bottomCenter,
                  child: Text('south'.tr, style: cardinal),
                ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text('west'.tr, style: cardinal),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: Text('east'.tr, style: cardinal),
                ),
              ],
            ),
          ),
        ),

        // Qibla Needle
        Transform.rotate(
          angle: ((qiblaDirection - heading) * (pi / 180)),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.location_on_rounded, size: 50, color: colors.primary),
              Container(
                height: 120,
                width: 4,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      colors.primary,
                      colors.primary.withValues(alpha: 0.1),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(
                height: 60,
              ), // Offset to center the needle properly
            ],
          ),
        ),

        // Center hub
        Container(
          width: 20,
          height: 20,
          decoration: BoxDecoration(
            color: colors.surface,
            shape: BoxShape.circle,
            border: Border.all(color: colors.primary, width: 3),
            boxShadow: [
              BoxShadow(
                color: colors.shadow.withValues(alpha: 0.2),
                blurRadius: 5,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _HelperItem extends StatelessWidget {
  final IconData icon;
  final String text;
  const _HelperItem({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    final color = context.colors.onSurfaceVariant;
    return Expanded(
      child: Column(
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(height: 5),
          Text(
            text,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 10, color: color),
          ),
        ],
      ),
    );
  }
}
