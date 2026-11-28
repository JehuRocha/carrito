import 'dart:async';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter_bluetooth_serial/flutter_bluetooth_serial.dart';

// ─── MODELO DE TELEMETRÍA ───────────────────────────────────────────────────
class TelemetryFrame {
  final List<int> sensors; // 16 valores 0|1
  final int error; // -1500 a +1500
  final int pwmLeft; // 0-255
  final int pwmRight; // 0-255
  final int pidCorrection; // valor crudo

  const TelemetryFrame({
    required this.sensors,
    required this.error,
    required this.pwmLeft,
    required this.pwmRight,
    required this.pidCorrection,
  });

  factory TelemetryFrame.zero() => TelemetryFrame(
        sensors: List.filled(16, 0),
        error: 0,
        pwmLeft: 0,
        pwmRight: 0,
        pidCorrection: 0,
      );

  /// Parsea: S:0000000001111100|E:1450|L:218|R:82|PID:68
  static TelemetryFrame? parse(String line) {
    try {
      final parts = <String, String>{};
      for (final segment in line.trim().split('|')) {
        final idx = segment.indexOf(':');
        if (idx < 0) continue;
        parts[segment.substring(0, idx)] = segment.substring(idx + 1);
      }
      final sStr = parts['S'] ?? '';
      if (sStr.length != 16) return null;
      final sensors = sStr.split('').map(int.parse).toList();
      return TelemetryFrame(
        sensors: sensors,
        error: int.parse(parts['E'] ?? '0'),
        pwmLeft: int.parse(parts['L'] ?? '0'),
        pwmRight: int.parse(parts['R'] ?? '0'),
        pidCorrection: int.parse(parts['PID'] ?? '0'),
      );
    } catch (_) {
      return null;
    }
  }
}

// ─── ESTADO DE CONEXIÓN ─────────────────────────────────────────────────────
enum BtStatus { disconnected, connecting, connected, error }

// ─── CONTROLADOR PRINCIPAL ──────────────────────────────────────────────────
class RobotController extends ChangeNotifier {
  // ── Bluetooth ──
  BluetoothConnection? _connection;
  BtStatus _btStatus = BtStatus.disconnected;
  String _btDeviceName = '';
  String _btError = '';
  final StringBuffer _rxBuffer = StringBuffer();

  BtStatus get btStatus => _btStatus;
  String get btDeviceName => _btDeviceName;
  String get btError => _btError;
  bool get isConnected => _btStatus == BtStatus.connected;

  // ── Telemetría ──
  TelemetryFrame _frame = TelemetryFrame.zero();
  TelemetryFrame get frame => _frame;

  // ── Parámetros PID (con valores default del Arduino) ──
  double _kp = 0.24;
  double _ki = 0.00;
  double _kd = 1.10;
  int _velBase = 88;

  double get kp => _kp;
  double get ki => _ki;
  double get kd => _kd;
  int get velBase => _velBase;

  // ── Cronómetro ──
  final Stopwatch _stopwatch = Stopwatch();
  Timer? _tickTimer;
  Duration get elapsed => _stopwatch.elapsed;
  bool get isRunning => _stopwatch.isRunning;

  // ── Modo simulación ──
  bool _simMode = false;
  Timer? _simTimer;
  final Random _rng = Random(); // used in _simulateFrame
  double _simPhase = 0;
  bool get simMode => _simMode;

  // ── Debounce PID ──
  Timer? _pidDebounce;

  // ───────────────────────────────────────────────────────────────────────────
  // BLUETOOTH
  // ───────────────────────────────────────────────────────────────────────────
  Future<List<BluetoothDevice>> getPairedDevices() async {
    try {
      return await FlutterBluetoothSerial.instance.getBondedDevices();
    } catch (_) {
      return [];
    }
  }

  Future<void> connect(BluetoothDevice device) async {
    if (_btStatus == BtStatus.connecting) return;
    _btStatus = BtStatus.connecting;
    _btDeviceName = device.name ?? device.address;
    _btError = '';
    notifyListeners();
    try {
      final conn = await BluetoothConnection.toAddress(device.address);
      _connection = conn;
      _btStatus = BtStatus.connected;
      _rxBuffer.clear();
      notifyListeners();
      conn.input!.listen(
        _onData,
        onDone: _onDisconnect,
        onError: (_) => _onDisconnect(),
        cancelOnError: true,
      );
    } catch (e) {
      _btStatus = BtStatus.error;
      _btError = e.toString();
      notifyListeners();
    }
  }

  void disconnect() {
    _connection?.dispose();
    _connection = null;
    _btStatus = BtStatus.disconnected;
    _btDeviceName = '';
    notifyListeners();
  }

  void _onData(Uint8List data) {
    final incoming = String.fromCharCodes(data);
    _rxBuffer.write(incoming);
    var buf = _rxBuffer.toString();
    int nl;
    while ((nl = buf.indexOf('\n')) >= 0) {
      final line = buf.substring(0, nl);
      buf = buf.substring(nl + 1);
      final f = TelemetryFrame.parse(line);
      if (f != null) {
        _frame = f;
        notifyListeners();
      }
    }
    _rxBuffer.clear();
    _rxBuffer.write(buf);
  }

  void _onDisconnect() {
    _connection = null;
    _btStatus = BtStatus.disconnected;
    notifyListeners();
  }

  void _send(String cmd) {
    if (!isConnected) return;
    try {
      _connection!.output.add(Uint8List.fromList('$cmd\n'.codeUnits));
    } catch (_) {}
  }

  // ───────────────────────────────────────────────────────────────────────────
  // COMANDOS
  // ───────────────────────────────────────────────────────────────────────────
  void sendRun() => _send('CMD:RUN');
  void sendStop() => _send('CMD:STOP');

  void _sendPidDebounced() {
    _pidDebounce?.cancel();
    _pidDebounce = Timer(const Duration(milliseconds: 150), () {
      _send('KP:${_kp.toStringAsFixed(4)}');
      _send('KI:${_ki.toStringAsFixed(4)}');
      _send('KD:${_kd.toStringAsFixed(4)}');
      _send('VEL:$_velBase');
    });
  }

  void setKp(double v) {
    _kp = double.parse(v.toStringAsFixed(4));
    notifyListeners();
    _sendPidDebounced();
  }

  void setKi(double v) {
    _ki = double.parse(v.toStringAsFixed(4));
    notifyListeners();
    _sendPidDebounced();
  }

  void setKd(double v) {
    _kd = double.parse(v.toStringAsFixed(4));
    notifyListeners();
    _sendPidDebounced();
  }

  void setVelBase(int v) {
    _velBase = v.clamp(0, 255);
    notifyListeners();
    _sendPidDebounced();
  }

  // ───────────────────────────────────────────────────────────────────────────
  // CRONÓMETRO
  // ───────────────────────────────────────────────────────────────────────────
  void startTimer() {
    if (!_stopwatch.isRunning) {
      _stopwatch.start();
      sendRun();
      _tickTimer ??= Timer.periodic(const Duration(milliseconds: 17), (_) {
        notifyListeners();
      });
    }
  }

  void pauseTimer() {
    _stopwatch.stop();
    sendStop();
    notifyListeners();
  }

  void resetTimer() {
    _stopwatch
      ..stop()
      ..reset();
    _tickTimer?.cancel();
    _tickTimer = null;
    notifyListeners();
  }

  // ───────────────────────────────────────────────────────────────────────────
  // PARO DE EMERGENCIA
  // ───────────────────────────────────────────────────────────────────────────
  void emergencyStop() {
    _stopwatch.stop();
    _tickTimer?.cancel();
    _tickTimer = null;
    sendStop();
    notifyListeners();
  }

  // ───────────────────────────────────────────────────────────────────────────
  // MODO SIMULACIÓN
  // ───────────────────────────────────────────────────────────────────────────
  void toggleSimMode() {
    _simMode = !_simMode;
    if (_simMode) {
      _simTimer = Timer.periodic(const Duration(milliseconds: 40), (_) {
        _simulateFrame();
      });
    } else {
      _simTimer?.cancel();
      _frame = TelemetryFrame.zero();
    }
    notifyListeners();
  }

  void _simulateFrame() {
    _simPhase += 0.05;
    // Error oscila simulando curvas S
    final rawErr = (sin(_simPhase) * 800 + sin(_simPhase * 2.3) * 300 +
            (_rng.nextDouble() - 0.5) * 30)
        .toInt();
    final err = rawErr.clamp(-1500, 1500);

    // Sensores: centro en [7,8], spread según error
    final center = 7.5 + err / 200.0;
    final sensors = List.generate(16, (i) {
      final dist = (i - center).abs();
      return dist < 1.8 ? 1 : 0;
    });

    final pid = (err * _kp).toInt().clamp(-255, 255);
    final base = _velBase;
    final left = (base + pid).clamp(-255, 255);
    final right = (base - pid).clamp(-255, 255);

    _frame = TelemetryFrame(
      sensors: sensors,
      error: err,
      pwmLeft: left < 0 ? 0 : left,
      pwmRight: right < 0 ? 0 : right,
      pidCorrection: pid,
    );
    notifyListeners();
  }

  @override
  void dispose() {
    _pidDebounce?.cancel();
    _tickTimer?.cancel();
    _simTimer?.cancel();
    _connection?.dispose();
    super.dispose();
  }
}
