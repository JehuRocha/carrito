import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/controller/robot_controller.dart';
import '../../core/theme/app_theme.dart';

/// Cronómetro de carrera con controles Iniciar/Pausar/Reiniciar.
class RaceTimer extends StatelessWidget {
  const RaceTimer({super.key});

  String _format(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    final cs = (d.inMilliseconds.remainder(1000) ~/ 10).toString().padLeft(2, '0');
    return '$m:$s.$cs';
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<RobotController>(
      builder: (_, ctrl, __) {
        final running = ctrl.isRunning;
        final elapsed = ctrl.elapsed;

        return Column(
          children: [
            // Display del tiempo
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: running ? AppColors.green.withValues(alpha: 0.5) : AppColors.cardBorder,
                ),
                boxShadow: running
                    ? [BoxShadow(color: AppColors.green.withValues(alpha: 0.1), blurRadius: 20, spreadRadius: 2)]
                    : null,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  if (running)
                    Container(
                      width: 8,
                      height: 8,
                      margin: const EdgeInsets.only(right: 10, bottom: 2),
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.green,
                      ),
                    ),
                  Text(
                    _format(elapsed),
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 42,
                      fontWeight: FontWeight.bold,
                      fontFeatures: [FontFeature.tabularFigures()],
                      letterSpacing: 2,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            // Controles
            Row(
              children: [
                // INICIAR / PAUSAR
                Expanded(
                  flex: 2,
                  child: _TimerButton(
                    label: running ? 'PAUSAR' : 'INICIAR',
                    icon: running ? Icons.pause_rounded : Icons.play_arrow_rounded,
                    color: running ? AppColors.amber : AppColors.green,
                    onTap: () {
                      if (running) {
                        ctrl.pauseTimer();
                      } else {
                        ctrl.startTimer();
                      }
                    },
                  ),
                ),
                const SizedBox(width: 8),
                // REINICIAR
                Expanded(
                  flex: 1,
                  child: _TimerButton(
                    label: 'RESET',
                    icon: Icons.refresh_rounded,
                    color: AppColors.textSecondary,
                    onTap: () {
                      ctrl.resetTimer();
                    },
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _TimerButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _TimerButton({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withValues(alpha: 0.4)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.bold,
                fontSize: 13,
                letterSpacing: 1,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
