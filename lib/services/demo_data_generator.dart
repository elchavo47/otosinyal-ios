import 'dart:async';
import 'dart:math';
import '../models/obd_data.dart';

class DemoDataGenerator {
  Timer? _timer;
  final _random = Random();
  int _tick = 0;

  void start(Function(ObdData) onData) {
    stop();
    _tick = 0;
    onData(_generateData());
    _timer = Timer.periodic(const Duration(milliseconds: 1000), (_) => onData(_generateData()));
  }

  void stop() { _timer?.cancel(); _timer = null; }

  ObdData _generateData() {
    _tick++;
    final wave = sin(_tick / 4.0);
    final rpm = (2050 + wave * 850 + _random.nextInt(180)).round().clamp(800, 4200).toInt();
    final speed = (72 + wave * 24 + _random.nextInt(5)).round().clamp(0, 150).toInt();
    final map = (150 + mathMax(0, wave) * 75 + _random.nextInt(8)).round().clamp(98, 235).toInt();
    final load = (28 + wave * 15 + _random.nextInt(5)).round().clamp(5, 95).toInt();
    final throttle = (22 + wave * 18 + _random.nextDouble() * 3).clamp(0.0, 100.0);
    final stft = (wave * 3.5 + (_random.nextDouble() - 0.5) * 2).clamp(-25.0, 25.0);
    final ltft = (1.2 + (_random.nextDouble() - 0.5) * 0.8).clamp(-15.0, 15.0);
    final timing = (14.0 + wave * 8 + (_random.nextDouble() - 0.5) * 2).clamp(-10.0, 40.0);
    final iat = 32 + _random.nextInt(6);
    final fuel = (62 + (_random.nextDouble() - 0.5) * 2).clamp(0.0, 100.0);

    return ObdData(
      speed: speed,
      rpm: rpm,
      engineTemp: 90 + _random.nextInt(4),
      voltage: 13.8 + (_random.nextDouble() * .4),
      boostKpa: map,
      engineLoadPercent: load,
      throttlePercent: throttle,
      shortFuelTrimB1: stft,
      longFuelTrimB1: ltft,
      timingAdvance: timing,
      intakeAirTemp: iat,
      fuelTankLevel: fuel,
      barometricKpa: 101,
    );
  }

  double mathMax(double a, double b) => a > b ? a : b;
}
