import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../core/controller/robot_controller.dart';
import '../../core/theme/app_theme.dart';

/// Botón de paro de emergencia grande, ergonómico y muy visible.
class EmergencyStop extends StatefulWidget {
  const EmergencyStop({super.key});

  @override
  State<EmergencyStop> createState() => _EmergencyStopState();
}

class _EmergencyStopState extends State<EmergencyStop>
    with SingleTickerProviderStateMixin {
  late AnimationController _glowCtrl;
  late Animation<double> _glowAnim;
  bool _pressed = false;

  @override
  void initState() {
    super.initState();
    _glowCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
    _glowAnim = Tween(begin: 0.3, end: 1.0).animate(
      CurvedAnimation(parent: _glowCtrl, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _glowCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        HapticFeedback.heavyImpact();
        context.read<RobotController>().emergencyStop();
        _showFeedback(context);
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedBuilder(
        animation: _glowAnim,
        builder: (_, __) {
          return AnimatedScale(
            scale: _pressed ? 0.94 : 1.0,
            duration: const Duration(milliseconds: 80),
            child: Container(
              height: 68,
              decoration: BoxDecoration(
                color: AppColors.stop.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: AppColors.stop.withValues(alpha: _pressed ? 0.9 : _glowAnim.value * 0.7),
                  width: 2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.stopGlow.withValues(alpha: _glowAnim.value * 0.5),
                    blurRadius: 20,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.stop.withValues(alpha: 0.2),
                      border: Border.all(color: AppColors.stop, width: 2),
                    ),
                    child: const Icon(
                      Icons.stop_rounded,
                      color: AppColors.stop,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'PARO DE EMERGENCIA',
                        style: TextStyle(
                          color: AppColors.stop,
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.5,
                        ),
                      ),
                      Text(
                        'CMD:STOP • Pausa cronómetro',
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _showFeedback(BuildContext ctx) {
    ScaffoldMessenger.of(ctx).clearSnackBars();
    ScaffoldMessenger.of(ctx).showSnackBar(
      SnackBar(
        content: const Row(
          children: [
            Icon(Icons.stop_circle, color: Colors.white),
            SizedBox(width: 10),
            Text('¡PARO DE EMERGENCIA enviado!', style: TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
        backgroundColor: AppColors.stop,
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }
}
