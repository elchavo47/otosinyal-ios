import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:otosinyal_obd2/core/app_colors.dart';
import 'package:otosinyal_obd2/providers/obd_provider.dart';
import 'package:otosinyal_obd2/providers/units_provider.dart';
import 'package:otosinyal_obd2/screens/advanced_diagnostics_screen.dart';
import 'package:otosinyal_obd2/l10n/tx.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final obd = context.watch<ObdProvider>();
    final units = context.watch<UnitsProvider>();
    final data = obd.data;
    final live = obd.isRealMode || obd.isDemoMode;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            const _DashboardHeader(),
            const SizedBox(height: 6),
            const _SectionTabs(),
            const SizedBox(height: 8),
            Expanded(
              child: live
                  ? SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(12, 4, 12, 20),
                      child: Column(
                        children: [
                          // === PRIMARY GAUGES: Speed + RPM ===
                          Row(
                            children: [
                              Expanded(
                                child: _GaugeMetric(
                                  label: tx('Hız'),
                                  value: '${units.displaySpeed(data.speed)}',
                                  unit: units.speedUnit,
                                  progress: units.displaySpeed(data.speed) / (units.isMetric ? 260 : 160),
                                  color: AppColors.accentBright,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: _GaugeMetric(
                                  label: tx('Motor Devri'),
                                  value: '${data.rpm}',
                                  unit: 'rpm',
                                  progress: data.rpm / 8000,
                                  color: data.rpm > 6000 ? AppColors.danger : AppColors.accentBright,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          // === SECONDARY GAUGES: Temp + Boost ===
                          Row(
                            children: [
                              Expanded(
                                child: _GaugeMetric(
                                  label: tx('Motor Sıcaklığı'),
                                  value: '${units.displayTemp(data.engineTemp)}',
                                  unit: units.tempUnit,
                                  progress: data.engineTemp / 130,
                                  color: data.engineTemp > 105
                                      ? AppColors.danger
                                      : data.engineTemp > 95
                                          ? AppColors.warning
                                          : AppColors.success,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: _GaugeMetric(
                                  label: tx('Emme Manifoldu'),
                                  value: _boostText(data, obd),
                                  unit: obd.barometricKpa == null ? 'kPa' : 'bar',
                                  progress: data.boostKpa == null ? 0 : data.boostKpa! / 250,
                                  color: AppColors.info,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          // === ENGINE DATA GRID ===
                          _SectionLabel(tx('MOTOR VERİLERİ')),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              Expanded(child: _CompactTile(
                                icon: Icons.speed_rounded,
                                label: tx('Motor Yükü'),
                                value: data.engineLoadPercent != null ? '${data.engineLoadPercent}' : '--',
                                unit: '%',
                                color: AppColors.info,
                              )),
                              const SizedBox(width: 6),
                              Expanded(child: _CompactTile(
                                icon: Icons.tune_rounded,
                                label: tx('Gaz Kelebeği'),
                                value: data.throttlePercent != null ? data.throttlePercent!.toStringAsFixed(0) : '--',
                                unit: '%',
                                color: AppColors.accentBright,
                              )),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              Expanded(child: _CompactTile(
                                icon: Icons.thermostat_rounded,
                                label: tx('Emme Havası'),
                                value: data.intakeAirTemp != null ? '${data.intakeAirTemp}' : '--',
                                unit: '°C',
                                color: AppColors.info,
                              )),
                              const SizedBox(width: 6),
                              Expanded(child: _CompactTile(
                                icon: Icons.timer_rounded,
                                label: tx('Ateşleme'),
                                value: data.timingAdvance != null ? data.timingAdvance!.toStringAsFixed(1) : '--',
                                unit: '°',
                                color: AppColors.warning,
                              )),
                            ],
                          ),
                          const SizedBox(height: 10),
                          // === FUEL DATA ===
                          _SectionLabel(tx('YAKIT SİSTEMİ')),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              Expanded(child: _CompactTile(
                                icon: Icons.local_gas_station_rounded,
                                label: tx('Yakıt Seviyesi'),
                                value: data.fuelTankLevel != null ? data.fuelTankLevel!.toStringAsFixed(0) : '--',
                                unit: '%',
                                color: (data.fuelTankLevel ?? 50) < 15 ? AppColors.danger : AppColors.success,
                              )),
                              const SizedBox(width: 6),
                              Expanded(child: _CompactTile(
                                icon: Icons.compare_arrows_rounded,
                                label: 'STFT B1',
                                value: data.shortFuelTrimB1 != null ? data.shortFuelTrimB1!.toStringAsFixed(1) : '--',
                                unit: '%',
                                color: _fuelTrimColor(data.shortFuelTrimB1),
                              )),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              Expanded(child: _CompactTile(
                                icon: Icons.trending_flat_rounded,
                                label: 'LTFT B1',
                                value: data.longFuelTrimB1 != null ? data.longFuelTrimB1!.toStringAsFixed(1) : '--',
                                unit: '%',
                                color: _fuelTrimColor(data.longFuelTrimB1),
                              )),
                              const SizedBox(width: 6),
                              Expanded(child: _CompactTile(
                                icon: Icons.compress_rounded,
                                label: tx('Baro Basınç'),
                                value: data.barometricKpa != null ? '${data.barometricKpa}' : '--',
                                unit: 'kPa',
                                color: AppColors.info,
                              )),
                            ],
                          ),
                          const SizedBox(height: 10),
                          // === SYSTEM STATUS ===
                          _SectionLabel(tx('SİSTEM DURUMU')),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              Expanded(
                                child: _StatusTile(
                                  icon: Icons.battery_charging_full_rounded,
                                  label: tx('Akü Voltajı'),
                                  value: data.voltage > 0 ? data.voltage.toStringAsFixed(1) : '--',
                                  unit: 'V',
                                  status: obd.batteryAlert
                                      ? _TileStatus.danger
                                      : obd.batteryNormal
                                          ? _TileStatus.ok
                                          : _TileStatus.neutral,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: _StatusTile(
                                  icon: Icons.cable_rounded,
                                  label: tx('Protokol'),
                                  value: obd.protocolName?.isNotEmpty == true ? obd.protocolName! : '--',
                                  unit: '',
                                  status: _TileStatus.neutral,
                                  smallValue: true,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              Expanded(
                                child: _StatusTile(
                                  icon: Icons.warning_amber_rounded,
                                  label: tx('Motor Durumu'),
                                  value: obd.milOn == null ? '--' : (obd.milOn! ? tx('MIL') : tx('OK')),
                                  unit: '',
                                  status: obd.milOn == true ? _TileStatus.danger : _TileStatus.ok,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: _StatusTile(
                                  icon: Icons.fact_check_outlined,
                                  label: tx('Arıza Kodu'),
                                  value: '${obd.dtcEntries.length}',
                                  unit: tx('kod'),
                                  status: obd.dtcEntries.isNotEmpty ? _TileStatus.danger : _TileStatus.ok,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    )
                  : const _NotLive(),
            ),
          ],
        ),
      ),
    );
  }

  static String _boostText(ObdData data, ObdProvider obd) {
    if (data.boostKpa == null) return '--';
    if (obd.barometricKpa == null) return '${data.boostKpa}';
    return ((data.boostKpa! - obd.barometricKpa!) / 100).toStringAsFixed(2);
  }

  static Color _fuelTrimColor(double? val) {
    if (val == null) return AppColors.unsupported;
    if (val.abs() > 25) return AppColors.danger;
    if (val.abs() > 10) return AppColors.warning;
    return AppColors.success;
  }
}

class _DashboardHeader extends StatelessWidget {
  const _DashboardHeader();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 0),
      child: SizedBox(
        height: 40,
        child: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: AppColors.accentBright.withValues(alpha: .12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.speed_rounded, color: AppColors.accentBright, size: 18),
            ),
            const SizedBox(width: 10),
            const Text(
              'OtoSinyal',
              style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w900, letterSpacing: -.3),
            ),
            const Spacer(),
            Consumer<ObdProvider>(
              builder: (_, obd, __) {
                final connected = obd.isRealMode;
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: connected ? AppColors.success.withValues(alpha: .12) : Colors.white.withValues(alpha: .06),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: connected ? AppColors.success.withValues(alpha: .3) : Colors.white12),
                  ),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: connected ? AppColors.success : Colors.white38,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      connected ? tx('BAĞLI') : tx('BAĞLI DEĞİL'),
                      style: TextStyle(
                        color: connected ? AppColors.success : Colors.white54,
                        fontSize: 8,
                        fontWeight: FontWeight.w900,
                        letterSpacing: .3,
                      ),
                    ),
                  ]),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionTabs extends StatelessWidget {
  const _SectionTabs();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: Container(
        height: 36,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: .04),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          children: [
            Expanded(
              child: Container(
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.accentBright.withValues(alpha: .15),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.accentBright.withValues(alpha: .3)),
                ),
                child: Text(tx('CANLI VERİLER'), style: const TextStyle(color: AppColors.accentBright, fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: .3)),
              ),
            ),
            Expanded(
              child: InkWell(
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const AdvancedDiagnosticsScreen()),
                ),
                child: Center(
                  child: Text(tx('GELİŞMİŞ TEŞHİS'), style: const TextStyle(color: Colors.white38, fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: .3)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Padding(
        padding: const EdgeInsets.only(left: 2),
        child: Text(text, style: const TextStyle(color: Colors.white38, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: .8)),
      ),
    );
  }
}

class _GaugeMetric extends StatelessWidget {
  const _GaugeMetric({
    required this.label,
    required this.value,
    required this.unit,
    required this.progress,
    required this.color,
  });

  final String label;
  final String value;
  final String unit;
  final double progress;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 130,
      padding: const EdgeInsets.fromLTRB(11, 10, 11, 8),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            color.withValues(alpha: .06),
            AppColors.cardBg.withValues(alpha: .5),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: .18)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(color: color.withValues(alpha: .7), fontSize: 9.5, fontWeight: FontWeight.w800, letterSpacing: .2)),
          const Spacer(),
          Center(
            child: SizedBox(
              width: 100,
              height: 70,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  CustomPaint(
                    size: const Size(100, 68),
                    painter: _DashboardArcPainter(progress.clamp(0.0, 1.0), color),
                  ),
                  Positioned(
                    top: 26,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(value, style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w900, letterSpacing: -1)),
                        const SizedBox(width: 3),
                        Padding(
                          padding: const EdgeInsets.only(bottom: 3),
                          child: Text(unit, style: TextStyle(color: color.withValues(alpha: .6), fontSize: 9, fontWeight: FontWeight.w700)),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DashboardArcPainter extends CustomPainter {
  const _DashboardArcPainter(this.progress, this.color);
  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(10, 8, size.width - 20, size.height - 18);
    final bg = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round
      ..color = color.withValues(alpha: .12);
    final fg = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round
      ..color = color;
    const start = 3.45;
    const sweep = 2.73;
    canvas.drawArc(rect, start, sweep, false, bg);
    canvas.drawArc(rect, start, sweep * progress, false, fg);
    final tick = Paint()..strokeWidth = 1..color = Colors.white.withValues(alpha: .1);
    for (var i = 0; i <= 10; i++) {
      final a = start + sweep * (i / 10);
      final c = rect.center;
      final r1 = rect.width / 2 - 1;
      final r2 = r1 + 3;
      canvas.drawLine(Offset(c.dx + r1 * math.cos(a), c.dy - r1 * math.sin(a)), Offset(c.dx + r2 * math.cos(a), c.dy - r2 * math.sin(a)), tick);
    }
  }

  @override
  bool shouldRepaint(covariant _DashboardArcPainter oldDelegate) => oldDelegate.progress != progress || oldDelegate.color != color;
}

class _CompactTile extends StatelessWidget {
  const _CompactTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.unit,
    required this.color,
  });

  final IconData icon;
  final String label;
  final String value;
  final String unit;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 64,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.cardBg.withValues(alpha: .4),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: .12)),
      ),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: color.withValues(alpha: .08),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(icon, color: color, size: 15),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white38, fontSize: 8, fontWeight: FontWeight.w800)),
                const SizedBox(height: 2),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(value, style: TextStyle(color: value == '--' ? Colors.white24 : Colors.white, fontSize: 18, fontWeight: FontWeight.w900, letterSpacing: -.5)),
                    if (unit.isNotEmpty) ...[
                      const SizedBox(width: 2),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 2),
                        child: Text(unit, style: TextStyle(color: color.withValues(alpha: .5), fontSize: 9, fontWeight: FontWeight.w700)),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

enum _TileStatus { ok, danger, neutral }

class _StatusTile extends StatelessWidget {
  const _StatusTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.unit,
    required this.status,
    this.smallValue = false,
  });

  final IconData icon;
  final String label;
  final String value;
  final String unit;
  final _TileStatus status;
  final bool smallValue;

  @override
  Widget build(BuildContext context) {
    final statusColor = status == _TileStatus.danger
        ? AppColors.danger
        : status == _TileStatus.ok
            ? AppColors.success
            : Colors.white54;

    return Container(
      height: 72,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: status == _TileStatus.danger
            ? AppColors.danger.withValues(alpha: .06)
            : AppColors.cardBg.withValues(alpha: .4),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: statusColor.withValues(alpha: .2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 13, color: statusColor),
              const SizedBox(width: 5),
              Expanded(
                child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white38, fontSize: 8, fontWeight: FontWeight.w800)),
              ),
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  color: statusColor,
                  shape: BoxShape.circle,
                ),
              ),
            ],
          ),
          const Spacer(),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: statusColor, fontSize: smallValue ? 12 : 20, fontWeight: FontWeight.w900),
                ),
              ),
              if (unit.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 1),
                  child: Text(unit, style: const TextStyle(color: Colors.white38, fontSize: 9, fontWeight: FontWeight.w700)),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _NotLive extends StatelessWidget {
  const _NotLive();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 28),
        child: Container(
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                AppColors.accentBright.withValues(alpha: .04),
                AppColors.cardBg.withValues(alpha: .3),
              ],
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white.withValues(alpha: .06)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: AppColors.accentBright.withValues(alpha: .08),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(Icons.speed_rounded, color: AppColors.accentBright, size: 30),
              ),
              const SizedBox(height: 14),
              Text(tx('Canlı veri yok'), style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              Text(
                tx('Ana sayfadan ECU bağlantısını başlat veya demo modunu aç.'),
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white38, fontSize: 11, height: 1.4),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
