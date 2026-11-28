import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../core/controller/robot_controller.dart';
import '../../core/theme/app_theme.dart';

/// Panel de ajuste PID con sliders + botones +/- y debounce de envío.
class PidPanel extends StatelessWidget {
  const PidPanel({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<RobotController>(
      builder: (_, ctrl, __) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.tune, size: 15, color: AppColors.amber),
                const SizedBox(width: 6),
                const Text(
                  'AJUSTE PID EN VIVO',
                  style: TextStyle(
                    color: AppColors.amber,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.5,
                  ),
                ),
                const Spacer(),
                // Indicador de envío
                const _SendIndicator(),
              ],
            ),
            const SizedBox(height: 12),
            _PidRow(
              label: 'Kp',
              value: ctrl.kp,
              min: 0.0,
              max: 2.0,
              divisions: 200,
              step: 0.01,
              decimals: 2,
              color: AppColors.cyan,
              onChanged: ctrl.setKp,
            ),
            const SizedBox(height: 8),
            _PidRow(
              label: 'Ki',
              value: ctrl.ki,
              min: 0.0,
              max: 1.0,
              divisions: 100,
              step: 0.001,
              decimals: 3,
              color: AppColors.motorL,
              onChanged: ctrl.setKi,
            ),
            const SizedBox(height: 8),
            _PidRow(
              label: 'Kd',
              value: ctrl.kd,
              min: 0.0,
              max: 5.0,
              divisions: 500,
              step: 0.05,
              decimals: 2,
              color: AppColors.motorR,
              onChanged: ctrl.setKd,
            ),
            const SizedBox(height: 8),
            _PidRowInt(
              label: 'VEL BASE',
              value: ctrl.velBase,
              min: 0,
              max: 255,
              step: 5,
              color: AppColors.green,
              onChanged: ctrl.setVelBase,
            ),
          ],
        );
      },
    );
  }
}

/// Fila PID para valores double
class _PidRow extends StatelessWidget {
  final String label;
  final double value;
  final double min;
  final double max;
  final int divisions;
  final double step;
  final int decimals;
  final Color color;
  final ValueChanged<double> onChanged;

  const _PidRow({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.divisions,
    required this.step,
    required this.decimals,
    required this.color,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 32,
          child: Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.bold,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
        // Valor
        Container(
          width: 60,
          alignment: Alignment.centerRight,
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: color.withValues(alpha: 0.25)),
          ),
          child: Text(
            value.toStringAsFixed(decimals),
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.bold,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
        const SizedBox(width: 6),
        // Botón -
        _StepButton(
          icon: Icons.remove,
          color: color,
          onTap: () {
            HapticFeedback.selectionClick();
            onChanged((value - step).clamp(min, max));
          },
        ),
        // Slider
        Expanded(
          child: SliderTheme(
            data: SliderThemeData(
              activeTrackColor: color,
              inactiveTrackColor: color.withValues(alpha: 0.15),
              thumbColor: color,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
              overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
              trackHeight: 3,
            ),
            child: Slider(
              value: value.clamp(min, max),
              min: min,
              max: max,
              divisions: divisions,
              onChanged: onChanged,
            ),
          ),
        ),
        // Botón +
        _StepButton(
          icon: Icons.add,
          color: color,
          onTap: () {
            HapticFeedback.selectionClick();
            onChanged((value + step).clamp(min, max));
          },
        ),
      ],
    );
  }
}

/// Fila PID para valores int
class _PidRowInt extends StatelessWidget {
  final String label;
  final int value;
  final int min;
  final int max;
  final int step;
  final Color color;
  final ValueChanged<int> onChanged;

  const _PidRowInt({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.step,
    required this.color,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 32,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 10,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
        Container(
          width: 60,
          alignment: Alignment.centerRight,
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: color.withValues(alpha: 0.25)),
          ),
          child: Text(
            value.toString(),
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.bold,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
        const SizedBox(width: 6),
        _StepButton(
          icon: Icons.remove,
          color: color,
          onTap: () {
            HapticFeedback.selectionClick();
            onChanged((value - step).clamp(min, max));
          },
        ),
        Expanded(
          child: SliderTheme(
            data: SliderThemeData(
              activeTrackColor: color,
              inactiveTrackColor: color.withValues(alpha: 0.15),
              thumbColor: color,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
              overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
              trackHeight: 3,
            ),
            child: Slider(
              value: value.toDouble().clamp(min.toDouble(), max.toDouble()),
              min: min.toDouble(),
              max: max.toDouble(),
              divisions: (max - min) ~/ step,
              onChanged: (v) => onChanged(v.round()),
            ),
          ),
        ),
        _StepButton(
          icon: Icons.add,
          color: color,
          onTap: () {
            HapticFeedback.selectionClick();
            onChanged((value + step).clamp(min, max));
          },
        ),
      ],
    );
  }
}

class _StepButton extends StatelessWidget {
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _StepButton({required this.icon, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          shape: BoxShape.circle,
          border: Border.all(color: color.withValues(alpha: 0.3)),
        ),
        child: Icon(icon, color: color, size: 14),
      ),
    );
  }
}

/// Pequeño indicador que parpadea cuando hay envío BT pendiente
class _SendIndicator extends StatelessWidget {
  const _SendIndicator();

  @override
  Widget build(BuildContext context) {
    // Simplificado: solo muestra icono estático. Para producción se podría
    // hacer un ValueNotifier con el estado del debounce.
    return const Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.wifi_tethering, size: 12, color: AppColors.amber),
        SizedBox(width: 4),
        Text('LIVE', style: TextStyle(color: AppColors.amber, fontSize: 9, fontWeight: FontWeight.bold, letterSpacing: 1)),
      ],
    );
  }
}
