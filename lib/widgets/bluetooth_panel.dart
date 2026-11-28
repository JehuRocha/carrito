import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bluetooth_serial/flutter_bluetooth_serial.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';
import '../../core/controller/robot_controller.dart';
import '../../core/theme/app_theme.dart';

class BluetoothPanel extends StatefulWidget {
  const BluetoothPanel({super.key});

  @override
  State<BluetoothPanel> createState() => _BluetoothPanelState();
}

class _BluetoothPanelState extends State<BluetoothPanel>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseCtrl;
  late Animation<double> _pulseAnim;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
    _pulseAnim = Tween(begin: 0.4, end: 1.0).animate(
      CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    super.dispose();
  }

  Future<void> _requestPermissionsAndScan(BuildContext ctx) async {
    // Android 12+ requiere BLUETOOTH_SCAN y BLUETOOTH_CONNECT
    final statuses = await [
      Permission.bluetoothScan,
      Permission.bluetoothConnect,
      Permission.locationWhenInUse,
    ].request();

    final denied = statuses.values.any((s) =>
        s == PermissionStatus.denied || s == PermissionStatus.permanentlyDenied);

    if (denied) {
      if (ctx.mounted) {
        ScaffoldMessenger.of(ctx).showSnackBar(
          const SnackBar(
            content: Text('Se requieren permisos de Bluetooth para continuar.'),
            backgroundColor: AppColors.red,
          ),
        );
      }
      return;
    }

    if (ctx.mounted) _showDeviceDialog(ctx);
  }

  Future<void> _showDeviceDialog(BuildContext ctx) async {
    final ctrl = ctx.read<RobotController>();
    final devices = await ctrl.getPairedDevices();

    if (!ctx.mounted) return;
    showModalBottomSheet<void>(
      context: ctx,
      backgroundColor: AppColors.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (shCtx) => _DeviceSheet(devices: devices, ctrl: ctrl),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<RobotController>(
      builder: (ctx, ctrl, _) {
        final status = ctrl.btStatus;
        final isConnected = status == BtStatus.connected;
        final isConnecting = status == BtStatus.connecting;

        Color dotColor;
        String label;
        switch (status) {
          case BtStatus.connected:
            dotColor = AppColors.green;
            label = ctrl.btDeviceName;
          case BtStatus.connecting:
            dotColor = AppColors.amber;
            label = 'Conectando…';
          case BtStatus.error:
            dotColor = AppColors.red;
            label = 'Error BT';
          case BtStatus.disconnected:
            dotColor = AppColors.textDisabled;
            label = 'Desconectado';
        }

        return GestureDetector(
          onTap: isConnected
              ? () => _confirmDisconnect(ctx, ctrl)
              : () => _requestPermissionsAndScan(ctx),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isConnected ? AppColors.green.withValues(alpha: 0.5) : AppColors.cardBorder,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Dot animado
                AnimatedBuilder(
                  animation: _pulseAnim,
                  builder: (_, __) {
                    final glow = isConnected || isConnecting;
                    return Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: dotColor,
                        boxShadow: glow
                            ? [
                                BoxShadow(
                                  color: dotColor.withValues(alpha: _pulseAnim.value * 0.8),
                                  blurRadius: 10,
                                  spreadRadius: 2,
                                )
                              ]
                            : null,
                      ),
                    );
                  },
                ),
                const SizedBox(width: 8),
                Icon(
                  isConnected ? Icons.bluetooth_connected : Icons.bluetooth,
                  size: 16,
                  color: dotColor,
                ),
                const SizedBox(width: 6),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 140),
                  child: Text(
                    label,
                    style: TextStyle(
                      color: isConnected ? AppColors.textPrimary : AppColors.textSecondary,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                Icon(
                  Icons.chevron_right,
                  size: 16,
                  color: AppColors.textDisabled,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _confirmDisconnect(BuildContext ctx, RobotController ctrl) async {
    final ok = await showDialog<bool>(
      context: ctx,
      builder: (_) => AlertDialog(
        backgroundColor: AppColors.card,
        title: const Text('Desconectar', style: TextStyle(color: AppColors.textPrimary)),
        content: Text(
          '¿Desconectar de ${ctrl.btDeviceName}?',
          style: const TextStyle(color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Desconectar', style: TextStyle(color: AppColors.red)),
          ),
        ],
      ),
    );
    if (ok == true) ctrl.disconnect();
  }
}

class _DeviceSheet extends StatelessWidget {
  final List<BluetoothDevice> devices;
  final RobotController ctrl;

  const _DeviceSheet({required this.devices, required this.ctrl});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 40,
          height: 4,
          margin: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: AppColors.cardBorder,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
          child: Row(
            children: [
              const Icon(Icons.bluetooth_searching, color: AppColors.cyan, size: 20),
              const SizedBox(width: 10),
              const Text(
                'Dispositivos emparejados',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Spacer(),
              TextButton.icon(
                onPressed: () async {
                  await FlutterBluetoothSerial.instance.openSettings();
                },
                icon: const Icon(Icons.settings, size: 16, color: AppColors.cyan),
                label: const Text('Config BT', style: TextStyle(color: AppColors.cyan, fontSize: 12)),
              ),
            ],
          ),
        ),
        const Divider(color: AppColors.cardBorder, height: 1),
        if (devices.isEmpty)
          Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              children: [
                const Icon(Icons.bluetooth_disabled, color: AppColors.textDisabled, size: 48),
                const SizedBox(height: 12),
                const Text(
                  'No hay dispositivos emparejados.\nVe a Configuración > Bluetooth y empareja tu HC-05/HC-06.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.textSecondary),
                ),
              ],
            ),
          )
        else
          ...devices.map(
            (dev) => ListTile(
              leading: const Icon(Icons.bluetooth, color: AppColors.cyan),
              title: Text(
                dev.name ?? 'Desconocido',
                style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w600),
              ),
              subtitle: Text(
                dev.address,
                style: const TextStyle(color: AppColors.textSecondary, fontSize: 11),
              ),
              trailing: const Icon(Icons.arrow_forward_ios, size: 14, color: AppColors.textDisabled),
              onTap: () {
                Navigator.pop(context);
                ctrl.connect(dev);
              },
            ),
          ),
        const SizedBox(height: 20),
      ],
    );
  }
}
