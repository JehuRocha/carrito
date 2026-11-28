import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/controller/robot_controller.dart';
import '../../core/theme/app_theme.dart';

/// Visualiza los 16 sensores IR y el error de posición.
class SensorBar extends StatelessWidget {
  const SensorBar({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<RobotController>(
      builder: (_, ctrl, __) {
        final sensors = ctrl.frame.sensors;
        final err = ctrl.frame.error;
        // Error rango real del Arduino: posicion - 750, siendo posicion 0..1500 -> -750..750
        // Pero el usuario especifica rango -2000..+2000, que el carrito puede tener en giros.
        // Normalizamos sobre ±1500 (rango real del centroide con 16 sensores).
        const maxErr = 1500;
        final errNorm = (err / maxErr).clamp(-1.0, 1.0);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Encabezado
            Row(
              children: [
                const Icon(Icons.sensors, size: 15, color: AppColors.cyan),
                const SizedBox(width: 6),
                const Text(
                  'SENSORES IR',
                  style: TextStyle(
                    color: AppColors.cyan,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.5,
                  ),
                ),
                const Spacer(),
                _ErrorBadge(err: err),
              ],
            ),
            const SizedBox(height: 10),
            // Fila de sensores
            Row(
              children: List.generate(16, (i) {
                final on = (i < sensors.length) && sensors[i] == 1;
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 1.5),
                    child: _SensorCell(index: i, on: on),
                  ),
                );
              }),
            ),
            const SizedBox(height: 8),
            // Barra de error
            _ErrorBar(normalized: errNorm),
            const SizedBox(height: 4),
            // Etiquetas extremos
            Row(
              children: const [
                Text('IZQ', style: TextStyle(color: AppColors.errorLeft, fontSize: 9, fontWeight: FontWeight.bold)),
                Spacer(),
                Text('DER', style: TextStyle(color: AppColors.errorRight, fontSize: 9, fontWeight: FontWeight.bold)),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _SensorCell extends StatelessWidget {
  final int index;
  final bool on;

  const _SensorCell({required this.index, required this.on});

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 60),
      height: 36,
      decoration: BoxDecoration(
        color: on ? AppColors.sensorOn : AppColors.sensorOff,
        borderRadius: BorderRadius.circular(5),
        border: Border.all(
          color: on ? AppColors.sensorBorderOn : AppColors.sensorBorderOff,
          width: 1,
        ),
        boxShadow: on
            ? [BoxShadow(color: AppColors.sensorOn.withValues(alpha: 0.5), blurRadius: 6)]
            : null,
      ),
      child: Center(
        child: Text(
          '${index + 1}',
          style: TextStyle(
            color: on ? AppColors.bg : AppColors.textDisabled,
            fontSize: 7,
            fontWeight: FontWeight.bold,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ),
    );
  }
}

class _ErrorBadge extends StatelessWidget {
  final int err;
  const _ErrorBadge({required this.err});

  @override
  Widget build(BuildContext context) {
    final color = err == 0
        ? AppColors.green
        : err < 0
            ? AppColors.errorLeft
            : AppColors.errorRight;
    final sign = err > 0 ? '+' : '';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Text(
        'ERR $sign$err',
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.bold,
          fontFeatures: const [FontFeature.tabularFigures()],
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}

class _ErrorBar extends StatelessWidget {
  final double normalized; // -1..+1
  const _ErrorBar({required this.normalized});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (_, constraints) {
        final w = constraints.maxWidth;
        const h = 10.0;
        final halfW = w / 2;
        final barWidth = (normalized.abs() * halfW).clamp(2.0, halfW);
        final left = normalized < 0 ? halfW - barWidth : halfW;

        final color = normalized < 0 ? AppColors.errorLeft : AppColors.errorRight;

        return Stack(
          clipBehavior: Clip.none,
          children: [
            // Fondo
            Container(
              width: w,
              height: h,
              decoration: BoxDecoration(
                color: AppColors.sensorOff,
                borderRadius: BorderRadius.circular(5),
              ),
            ),
            // Barra activa
            AnimatedPositioned(
              duration: const Duration(milliseconds: 60),
              left: left,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 60),
                width: barWidth,
                height: h,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(5),
                  boxShadow: [
                    BoxShadow(color: color.withValues(alpha: 0.5), blurRadius: 6),
                  ],
                ),
              ),
            ),
            // Línea central
            Positioned(
              left: halfW - 1,
              child: Container(
                width: 2,
                height: h,
                color: AppColors.textSecondary.withValues(alpha: 0.4),
              ),
            ),
          ],
        );
      },
    );
  }
}
