import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/controller/robot_controller.dart';
import '../../core/theme/app_theme.dart';
import '../widgets/bluetooth_panel.dart';
import '../widgets/sensor_bar.dart';
import '../widgets/motor_panel.dart';
import '../widgets/race_timer.dart';
import '../widgets/pid_panel.dart';
import '../widgets/emergency_stop.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            // ── App Bar personalizado ──────────────────────────────────────
            SliverToBoxAdapter(child: _AppHeader()),
            // ── Sensores IR ───────────────────────────────────────────────
            const SliverToBoxAdapter(
              child: _Card(
                child: SensorBar(),
              ),
            ),
            // ── Cronómetro ────────────────────────────────────────────────
            const SliverToBoxAdapter(
              child: _Card(
                label: 'CRONÓMETRO DE CARRERA',
                icon: Icons.timer_outlined,
                iconColor: AppColors.cyan,
                child: RaceTimer(),
              ),
            ),
            // ── Motores + PID ─────────────────────────────────────────────
            const SliverToBoxAdapter(
              child: _Card(
                label: 'TELEMETRÍA DE MOTORES',
                icon: Icons.electric_bolt,
                iconColor: AppColors.green,
                child: MotorPanel(),
              ),
            ),
            // ── Ajuste PID ────────────────────────────────────────────────
            const SliverToBoxAdapter(
              child: _Card(
                child: PidPanel(),
              ),
            ),
            // ── Paro de emergencia ─────────────────────────────────────────
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(12, 0, 12, 12),
                child: EmergencyStop(),
              ),
            ),
            // ── Bottom padding ────────────────────────────────────────────
            const SliverToBoxAdapter(child: SizedBox(height: 20)),
          ],
        ),
      ),
    );
  }
}

// ─── HEADER ─────────────────────────────────────────────────────────────────
class _AppHeader extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Consumer<RobotController>(
      builder: (_, ctrl, __) {
        return Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
          decoration: BoxDecoration(
            color: AppColors.surface,
            border: const Border(bottom: BorderSide(color: AppColors.cardBorder)),
          ),
          child: Row(
            children: [
              // Logo / título
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.cyan, AppColors.cyanDim],
                  ),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.directions_car, color: AppColors.bg, size: 20),
              ),
              const SizedBox(width: 10),
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'LINE FOLLOWER',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 2,
                    ),
                  ),
                  Text(
                    '16-IR · PID · HC-05',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 10,
                      letterSpacing: 1,
                    ),
                  ),
                ],
              ),
              const Spacer(),
              // Modo simulación
              _SimToggle(ctrl: ctrl),
              const SizedBox(width: 10),
              // Bluetooth
              const BluetoothPanel(),
            ],
          ),
        );
      },
    );
  }
}

class _SimToggle extends StatelessWidget {
  final RobotController ctrl;
  const _SimToggle({required this.ctrl});

  @override
  Widget build(BuildContext context) {
    final on = ctrl.simMode;
    return GestureDetector(
      onTap: ctrl.toggleSimMode,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: on ? AppColors.amber.withValues(alpha: 0.15) : AppColors.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: on ? AppColors.amber.withValues(alpha: 0.6) : AppColors.cardBorder,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              on ? Icons.science : Icons.science_outlined,
              size: 14,
              color: on ? AppColors.amber : AppColors.textDisabled,
            ),
            const SizedBox(width: 4),
            Text(
              on ? 'SIM' : 'SIM',
              style: TextStyle(
                color: on ? AppColors.amber : AppColors.textDisabled,
                fontSize: 10,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.8,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── CARD CONTAINER ──────────────────────────────────────────────────────────
class _Card extends StatelessWidget {
  final Widget child;
  final String? label;
  final IconData? icon;
  final Color? iconColor;

  const _Card({
    required this.child,
    this.label,
    this.icon,
    this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (label != null) ...[
            Row(
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 15, color: iconColor ?? AppColors.cyan),
                  const SizedBox(width: 6),
                ],
                Text(
                  label!,
                  style: TextStyle(
                    color: iconColor ?? AppColors.cyan,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.5,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
          ],
          child,
        ],
      ),
    );
  }
}
