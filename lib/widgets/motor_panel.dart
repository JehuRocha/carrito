import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/controller/robot_controller.dart';
import '../../core/theme/app_theme.dart';

/// Panel de telemetría: PWM motores + corrección PID.
class MotorPanel extends StatelessWidget {
  const MotorPanel({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<RobotController>(
      builder: (_, ctrl, __) {
        final l = ctrl.frame.pwmLeft;
        final r = ctrl.frame.pwmRight;
        final pid = ctrl.frame.pidCorrection;

        return Row(
          children: [
            Expanded(child: _MotorGauge(label: 'MOTOR IZQ', pwm: l, color: AppColors.motorL)),
            const SizedBox(width: 10),
            Expanded(child: _PidDisplay(value: pid)),
            const SizedBox(width: 10),
            Expanded(child: _MotorGauge(label: 'MOTOR DER', pwm: r, color: AppColors.motorR)),
          ],
        );
      },
    );
  }
}

class _MotorGauge extends StatelessWidget {
  final String label;
  final int pwm;
  final Color color;

  const _MotorGauge({required this.label, required this.pwm, required this.color});

  @override
  Widget build(BuildContext context) {
    final pct = (pwm / 255 * 100).clamp(0, 100).toInt();

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        children: [
          Text(
            label,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 9,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 8),
          // Valor PWM grande
          Text(
            pwm.toString().padLeft(3, ' '),
            style: TextStyle(
              color: color,
              fontSize: 28,
              fontWeight: FontWeight.bold,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          Text(
            'PWM',
            style: TextStyle(color: color.withValues(alpha: 0.5), fontSize: 9),
          ),
          const SizedBox(height: 8),
          // Barra vertical
          _VerticalBar(value: pwm / 255, color: color),
          const SizedBox(height: 6),
          Text(
            '$pct%',
            style: TextStyle(
              color: color.withValues(alpha: 0.8),
              fontSize: 11,
              fontWeight: FontWeight.w600,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _VerticalBar extends StatelessWidget {
  final double value; // 0..1
  final Color color;
  const _VerticalBar({required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    final filled = value.clamp(0.0, 1.0);
    return SizedBox(
      height: 60,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(4),
        child: Stack(
          alignment: Alignment.bottomCenter,
          children: [
            Container(color: AppColors.sensorOff, width: double.infinity, height: 60),
            AnimatedContainer(
              duration: const Duration(milliseconds: 80),
              height: 60 * filled,
              width: double.infinity,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [color, color.withValues(alpha: 0.4)],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PidDisplay extends StatelessWidget {
  final int value;
  const _PidDisplay({required this.value});

  @override
  Widget build(BuildContext context) {
    final isPos = value >= 0;
    final color = isPos ? AppColors.pidPositive : AppColors.pidNegative;
    final sign = isPos ? '+' : '';

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        children: [
          const Text(
            'CORRECCIÓN',
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 9,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'PID',
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 9,
              letterSpacing: 1.0,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            '$sign$value',
            style: TextStyle(
              color: color,
              fontSize: 24,
              fontWeight: FontWeight.bold,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 10),
          // Barra bidireccional
          _BidirBar(value: value / 255),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: color.withValues(alpha: 0.3)),
            ),
            child: Text(
              isPos ? '▶ DER' : '◀ IZQ',
              style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }
}

class _BidirBar extends StatelessWidget {
  final double value; // -1..+1
  const _BidirBar({required this.value});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (_, box) {
      final w = box.maxWidth;
      const h = 8.0;
      final norm = value.clamp(-1.0, 1.0);
      final barW = (norm.abs() * w / 2).clamp(2.0, w / 2);
      final left = norm < 0 ? w / 2 - barW : w / 2;
      final color = norm >= 0 ? AppColors.pidPositive : AppColors.pidNegative;

      return Stack(
        children: [
          Container(
            width: w,
            height: h,
            decoration: BoxDecoration(
              color: AppColors.sensorOff,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          AnimatedPositioned(
            duration: const Duration(milliseconds: 60),
            left: left,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 60),
              width: barW,
              height: h,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(4),
                boxShadow: [BoxShadow(color: color.withValues(alpha: 0.5), blurRadius: 4)],
              ),
            ),
          ),
          Positioned(
            left: w / 2 - 1,
            child: Container(width: 2, height: h, color: AppColors.textSecondary.withValues(alpha: 0.3)),
          ),
        ],
      );
    });
  }
}
