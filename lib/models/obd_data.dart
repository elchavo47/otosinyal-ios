class ObdData {
  final int rpm;
  final int speed;
  final int engineTemp;
  final double voltage;
  final int? boostKpa; // Manifold mutlak basıncı (MAP, PID 0B)
  final int? engineLoadPercent; // PID 04
  final double? throttlePercent; // PID 11
  final double? shortFuelTrimB1; // PID 06
  final double? longFuelTrimB1; // PID 07
  final double? timingAdvance; // PID 0E
  final int? intakeAirTemp; // PID 0F
  final double? fuelTankLevel; // PID 2F
  final int? barometricKpa; // PID 33

  const ObdData({
    this.rpm = 0,
    this.speed = 0,
    this.engineTemp = 0,
    this.voltage = 0.0,
    this.boostKpa,
    this.engineLoadPercent,
    this.throttlePercent,
    this.shortFuelTrimB1,
    this.longFuelTrimB1,
    this.timingAdvance,
    this.intakeAirTemp,
    this.fuelTankLevel,
    this.barometricKpa,
  });

  ObdData copyWith({
    int? rpm,
    int? speed,
    int? engineTemp,
    double? voltage,
    int? boostKpa,
    int? engineLoadPercent,
    double? throttlePercent,
    double? shortFuelTrimB1,
    double? longFuelTrimB1,
    double? timingAdvance,
    int? intakeAirTemp,
    double? fuelTankLevel,
    int? barometricKpa,
  }) {
    return ObdData(
      rpm: rpm ?? this.rpm,
      speed: speed ?? this.speed,
      engineTemp: engineTemp ?? this.engineTemp,
      voltage: voltage ?? this.voltage,
      boostKpa: boostKpa ?? this.boostKpa,
      engineLoadPercent: engineLoadPercent ?? this.engineLoadPercent,
      throttlePercent: throttlePercent ?? this.throttlePercent,
      shortFuelTrimB1: shortFuelTrimB1 ?? this.shortFuelTrimB1,
      longFuelTrimB1: longFuelTrimB1 ?? this.longFuelTrimB1,
      timingAdvance: timingAdvance ?? this.timingAdvance,
      intakeAirTemp: intakeAirTemp ?? this.intakeAirTemp,
      fuelTankLevel: fuelTankLevel ?? this.fuelTankLevel,
      barometricKpa: barometricKpa ?? this.barometricKpa,
    );
  }

  @override
  String toString() {
    return 'ObdData(rpm: $rpm, speed: $speed km/h, temp: $engineTemp°C, voltage: $voltage V, map: $boostKpa kPa, load: $engineLoadPercent%, throttle: $throttlePercent%, stft: $shortFuelTrimB1%, ltft: $longFuelTrimB1%, timing: $timingAdvance°, iat: $intakeAirTemp°C, fuel: $fuelTankLevel%, baro: $barometricKpa kPa)';
  }
}
