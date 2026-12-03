import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:otosinyal_obd2/core/app_colors.dart';
import 'package:otosinyal_obd2/providers/obd_provider.dart';
import 'package:otosinyal_obd2/providers/connection_mode_provider.dart';
import 'package:otosinyal_obd2/providers/units_provider.dart';
import 'package:otosinyal_obd2/providers/garage_provider.dart';
import 'package:otosinyal_obd2/screens/connect_screen.dart';
import 'package:otosinyal_obd2/services/diagnostic_report_service.dart';
import 'package:otosinyal_obd2/widget/common/oto_ui.dart';
import 'package:otosinyal_obd2/widget/home_screen/car_display.dart';
import 'package:otosinyal_obd2/widget/home_screen/connections_buttons.dart';
import 'package:otosinyal_obd2/widget/home_screen/header_bar.dart';
import 'package:otosinyal_obd2/widget/home_screen/telemetry_card.dart';
import 'package:otosinyal_obd2/screens/car_screen.dart';
import 'package:otosinyal_obd2/screens/performance_test_screen.dart';
import 'package:otosinyal_obd2/screens/live_pid_chart_screen.dart';
import 'package:otosinyal_obd2/l10n/tx.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  StreamSubscription<String>? _errorSubscription;
  bool _reportBusy=false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider = context.read<ObdProvider>();
      _errorSubscription = provider.errorEvents.listen((message) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(message), backgroundColor: AppColors.danger),
        );
      });
    });
  }

  @override
  void dispose() {
    _errorSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final obd = context.watch<ObdProvider>();
    final units = context.watch<UnitsProvider>();
    final data = obd.data;
    final vehicle=context.watch<GarageProvider>().activeVehicle;
    final speed = units.displaySpeed(data.speed);
    final speedMax = units.isMetric ? 240 : 150;
    final live = obd.isRealMode || obd.isDemoMode;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(14, 6, 14, 18),
          child: Column(
            children: [
              const HeaderBar(),
              const SizedBox(height: 8),
              _ConnectionSummary(obd: obd),
              const SizedBox(height: 10),
              if(!obd.isDeviceConnected)...[
                OtoEmptyState(
                  icon:Icons.cable_rounded,
                  title:tx('Aracını bağlayalım'),
                  body:tx('OBD adaptörünü seç; OTOSİNYAL VIN\'i okuyup aracı ve desteklenen özellikleri otomatik hazırlasın.'),
                  actionLabel:tx('OBD CİHAZINA BAĞLAN'),
                  onAction:()=>Navigator.of(context).push(MaterialPageRoute(builder:(_)=>const ConnectionScreen())),
                ),
                if(!obd.isDemoMode&&!obd.isRealMode)
                  Padding(
                    padding:const EdgeInsets.only(top:6),
                    child:TextButton.icon(
                      onPressed:obd.toggleDemoMode,
                      icon:const Icon(Icons.play_circle_outline_rounded,size:18),
                      label:Text(tx('Adaptörün yok mu? Demo modunda dene'),style:const TextStyle(fontWeight:FontWeight.w800)),
                    ),
                  ),
                const SizedBox(height:10),
              ],
              GestureDetector(
                onTap:()=>Navigator.of(context).push(MaterialPageRoute(builder:(_)=>const CarScreen())),
                child:const CarDisplay(),
              ),
              const SizedBox(height: 12),

              // === PERFORMANS TESTİ — HER ZAMAN GÖRÜNÜR ===
              _PerformanceShortcut(
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const PerformanceTestScreen()),
                ),
              ),
              const SizedBox(height: 12),

              // === HIZ + RPM GÖSTERGE ===
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 200,
                      child: TelemetryCard(
                        title: tx('Hız'),
                        value: speed.toDouble(),
                        unit: units.speedUnit,
                        iconPath: 'assets/images/svg/dashboard/speed.svg',
                        progress: (speed / speedMax).clamp(0.0, 1.0),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: SizedBox(
                      height: 200,
                      child: TelemetryCard(
                        title: 'RPM',
                        value: data.rpm.toDouble(),
                        unit: 'rpm',
                        iconPath: 'assets/images/svg/dashboard/engine.svg',
                        progress: (data.rpm / 8000).clamp(0.0, 1.0),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              // === CANLI DEĞERLER GRID — 2x2 MODERN KARTLAR ===
              Row(
                children: [
                  Expanded(child: _LiveValueCard(
                    icon: Icons.thermostat_rounded,
                    label: tx('SU SICAKLIĞI'),
                    value: '${units.displayTemp(data.engineTemp)}',
                    unit: units.tempUnit,
                    color: data.engineTemp > 110 ? AppColors.danger
                         : data.engineTemp > 95 ? AppColors.warning
                         : AppColors.info,
                    alert: data.engineTemp > 110,
                  )),
                  const SizedBox(width: 8),
                  Expanded(child: _LiveValueCard(
                    icon: Icons.battery_charging_full_rounded,
                    label: tx('AKÜ'),
                    value: data.voltage.toStringAsFixed(1),
                    unit: 'V',
                    color: data.voltage > 0 && (data.voltage < 11.8 || data.voltage > 15)
                        ? AppColors.danger : AppColors.success,
                    alert: data.voltage > 0 && (data.voltage < 11.8 || data.voltage > 15),
                  )),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(child: _LiveValueCard(
                    icon: Icons.oil_barrel_rounded,
                    label: tx('YAĞ SICAKLIĞI'),
                    value: obd.oilTempC == null ? '--' : '${obd.oilTempC}',
                    unit: '°C',
                    color: obd.oilTempC != null && obd.oilTempC! > 125
                        ? AppColors.danger : AppColors.info,
                    alert: obd.oilTempC != null && obd.oilTempC! > 125,
                  )),
                  const SizedBox(width: 8),
                  Expanded(child: _LiveValueCard(
                    icon: Icons.compress_rounded,
                    label: tx('TURBO'),
                    value: obd.boostGaugeBar != null
                        ? obd.boostGaugeBar!.toStringAsFixed(1)
                        : (data.boostKpa == null ? '--' : '${data.boostKpa}'),
                    unit: obd.boostGaugeBar != null ? 'bar' : 'kPa',
                    color: AppColors.info,
                  )),
                ],
              ),

              // === EK CANLI SENSÖRLER (varsa) ===
              if(live) ...[
                const SizedBox(height: 10),
                _ExtraLiveMetrics(obd: obd),
              ],

              const SizedBox(height: 10),
              ConnectionButtons(
                isConnected: obd.isRealMode,
                isDemoMode: obd.isDemoMode,
                onConnect: () => _toggleReal(context, obd),
                onViewDemo: () {
                  if (obd.isRealMode) {
                    _snack(context, tx('Önce ECU bağlantısını kesin'));
                    return;
                  }
                  obd.toggleDemoMode();
                },
              ),
              if(obd.isRealMode)...[
                const SizedBox(height:10),
                _ProductActions(
                  obd:obd,
                  reportBusy:_reportBusy,
                  canReport:vehicle!=null,
                  onAdapterTest:obd.isAdapterTesting?null:obd.testAdapterQuality,
                  onReport:vehicle==null||_reportBusy?null:() async {
                    setState(()=>_reportBusy=true);
                    final messenger=ScaffoldMessenger.of(context);
                    try {
                      await obd.runFullVehicleScan();
                      if(mounted)await DiagnosticReportService.createAndShare(vehicle:vehicle!,obd:obd);
                    } catch(error) {
                      messenger.showSnackBar(SnackBar(content:Text(tx('Sağlık raporu oluşturulamadı: {0}', [error]))));
                    } finally {if(mounted)setState(()=>_reportBusy=false);}
                  },
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _toggleReal(BuildContext context, ObdProvider obd) async {
    if (!obd.isDeviceConnected) {
      await Navigator.of(context).push(MaterialPageRoute(builder:(_)=>const ConnectionScreen()));
      return;
    }
    await obd.toggleRealMode();
    if (context.mounted && !obd.isRealMode && !obd.currentConnection.isReconnecting && !obd.isDemoMode) {
      _snack(context, tx('ECU ile iletişim kurulamadı'));
    }
  }

  void _snack(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: AppColors.danger),
    );
  }
}

/// Modern canlı değer kartı — gradient arka plan, büyük değer, durum rengi
class _LiveValueCard extends StatelessWidget {
  const _LiveValueCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.unit,
    required this.color,
    this.alert = false,
  });
  final IconData icon;
  final String label, value, unit;
  final Color color;
  final bool alert;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            color.withValues(alpha: .08),
            Colors.transparent,
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: alert ? color.withValues(alpha: .55) : color.withValues(alpha: .18),
          width: alert ? 1.3 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: .12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: color, size: 15),
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: .5),
                    fontSize: 8.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: .3,
                  ),
                ),
              ),
              if (alert)
                Container(
                  width: 7, height: 7,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: color,
                    boxShadow: [BoxShadow(color: color.withValues(alpha: .5), blurRadius: 6)],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                value,
                style: TextStyle(
                  color: alert ? color : Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -.8,
                  height: 1,
                ),
              ),
              const SizedBox(width: 3),
              Text(
                unit,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: .4),
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Desteklenen ek sensörler — EGR, Yakıt debisi, MAF vb. kompakt satırlar
class _ExtraLiveMetrics extends StatelessWidget {
  const _ExtraLiveMetrics({required this.obd});
  final ObdProvider obd;

  @override
  Widget build(BuildContext context) {
    final items = <_ExtraItem>[];
    if (obd.supportsFuelRate && obd.fuelRateLph != null) {
      items.add(_ExtraItem(Icons.local_gas_station_rounded, tx('YAKIT'), '${obd.fuelRateLph!.toStringAsFixed(1)} L/h', AppColors.warning));
    }
    if (obd.supportsMaf && obd.mafGps != null) {
      items.add(_ExtraItem(Icons.air_rounded, 'MAF', '${obd.mafGps!.toStringAsFixed(1)} g/s', AppColors.info));
    }
    if (obd.supportsEgrData && obd.egrCommandedPercent != null) {
      items.add(_ExtraItem(Icons.air_rounded, 'EGR', '${obd.egrCommandedPercent!.toStringAsFixed(0)}%', AppColors.info));
    }
    if (obd.supportsTorqueData && obd.actualTorquePercent != null) {
      items.add(_ExtraItem(Icons.bolt_rounded, tx('TORK'), '${obd.actualTorquePercent}%', AppColors.accentBright));
    }
    if (obd.supportsCatalystTemperature && obd.catalystTempC != null) {
      items.add(_ExtraItem(Icons.thermostat_rounded, tx('KATALİZÖR'), '${obd.catalystTempC!.toStringAsFixed(0)} °C', AppColors.warning));
    }
    final v = obd.controlModuleVoltage ?? obd.data.voltage;
    if (obd.supportsFuelRailPressure && obd.fuelRailPressureKpa != null) {
      items.add(_ExtraItem(Icons.oil_barrel_outlined, tx('YAKIT RAYI'), '${(obd.fuelRailPressureKpa!/1000).toStringAsFixed(1)} MPa', AppColors.info));
    }
    if (items.isEmpty) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: .06)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 6, height: 6,
                decoration: const BoxDecoration(shape: BoxShape.circle, color: AppColors.success),
              ),
              const SizedBox(width: 7),
              Text(tx('CANLI SENSÖRLER'), style: TextStyle(
                color: AppColors.success, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: .5,
              )),
              const Spacer(),
              Text('${items.length} ${tx('aktif')}', style: TextStyle(
                color: Colors.white.withValues(alpha: .35), fontSize: 9, fontWeight: FontWeight.w700,
              )),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: items.map((item) => _ExtraChip(item: item)).toList(),
          ),
        ],
      ),
    );
  }
}

class _ExtraItem {
  const _ExtraItem(this.icon, this.label, this.value, this.color);
  final IconData icon;
  final String label, value;
  final Color color;
}

class _ExtraChip extends StatelessWidget {
  const _ExtraChip({required this.item});
  final _ExtraItem item;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: item.color.withValues(alpha: .07),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: item.color.withValues(alpha: .18)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(item.icon, color: item.color, size: 13),
          const SizedBox(width: 5),
          Text(item.label, style: TextStyle(
            color: Colors.white.withValues(alpha: .5), fontSize: 8, fontWeight: FontWeight.w700,
          )),
          const SizedBox(width: 6),
          Text(item.value, style: TextStyle(
            color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800,
          )),
        ],
      ),
    );
  }
}

class _PerformanceShortcut extends StatelessWidget {
  const _PerformanceShortcut({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Container(
            padding: const EdgeInsets.fromLTRB(14, 13, 12, 13),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF321014), Color(0xFF160A0C)],
              ),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.accentBright.withValues(alpha: .62), width: 1.2),
              boxShadow: [
                BoxShadow(color: AppColors.accentBright.withValues(alpha: .14), blurRadius: 22, offset: const Offset(0, 8)),
              ],
            ),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: AppColors.accentBright.withValues(alpha: .12),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.accentBright.withValues(alpha: .32)),
                  ),
                  child: const Icon(Icons.speed_rounded, color: AppColors.accentBright, size: 27),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        Text(tx('PERFORMANS TESTİ'), style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w900, letterSpacing: .25)),
                        SizedBox(width: 7),
                        _NewBadge(),
                      ]),
                      SizedBox(height: 4),
                      Text('0-100 • 60-100 • 80-120 • 100-200  |  GPS + OBD', style: TextStyle(color: Colors.white60, fontSize: 11, fontWeight: FontWeight.w700)),
                      SizedBox(height: 2),
                      Text(tx('Hedefe ulaşınca otomatik durdurur ve kaydeder.'), style: TextStyle(color: AppColors.accentBright, fontSize: 11, fontWeight: FontWeight.w800)),
                    ],
                  ),
                ),
                const Icon(Icons.arrow_forward_ios_rounded, color: Colors.white54, size: 16),
              ],
            ),
          ),
        ),
      );
}

class _NewBadge extends StatelessWidget {
  const _NewBadge();
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
        decoration: BoxDecoration(color: AppColors.accentBright, borderRadius: BorderRadius.circular(7)),
        child: Text(tx('YENİ'), style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w900, letterSpacing: .5)),
      );
}

class _ProductActions extends StatelessWidget {
  const _ProductActions({required this.obd,required this.reportBusy,required this.canReport,required this.onAdapterTest,required this.onReport});
  final ObdProvider obd; final bool reportBusy,canReport; final VoidCallback? onAdapterTest,onReport;
  @override Widget build(BuildContext context){
    final result=obd.adapterQuality;
    final score=result?.score;
    final scoreColor=score==null?AppColors.textMuted:score>=80?AppColors.success:score>=55?AppColors.warning:AppColors.danger;
    return OtoCard(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Row(children:[const Icon(Icons.verified_user_rounded,color:AppColors.accentBright,size:20),const SizedBox(width:8),Expanded(child:Text(tx('ARAÇ SAĞLIK MERKEZİ'),style:TextStyle(fontWeight:FontWeight.w700,fontSize:11))),if(score!=null)OtoStatusBadge(label:tx('ADAPTÖR {0}/100', [score]),color:scoreColor)]),
      const SizedBox(height:7),
      Text(result==null?tx('Önce adaptörün hızını, paket kaybını ve uzun UDS desteğini ölç.'):result.verdict,style:TextStyle(color:Theme.of(context).colorScheme.onSurfaceVariant,fontSize: 11)),
      const SizedBox(height:11),
      Row(children:[
        Expanded(child:OutlinedButton.icon(onPressed:onAdapterTest,icon:obd.isAdapterTesting?const SizedBox(width:15,height:15,child:CircularProgressIndicator(strokeWidth:2)):const Icon(Icons.speed_rounded,size:17),label:Text(obd.isAdapterTesting?tx('ÖLÇÜLÜYOR'):tx('ADAPTÖR TESTİ'),style:const TextStyle(fontSize: 11,fontWeight:FontWeight.w700)))),
        const SizedBox(width:8),
        Expanded(child:FilledButton.icon(onPressed:onReport,icon:reportBusy?const SizedBox(width:15,height:15,child:CircularProgressIndicator(strokeWidth:2,color:Colors.white)):const Icon(Icons.health_and_safety_rounded,size:17),label:Text(reportBusy?'TARANIYOR':tx('SAĞLIK RAPORU'),style:const TextStyle(fontSize: 11,fontWeight:FontWeight.w700)))),
      ]),
      if(!canReport)...[const SizedBox(height:7),Text(tx('PDF için VIN ile oluşturulmuş araç profili bekleniyor.'),style:TextStyle(color:AppColors.warning,fontSize: 11))],
    ]));
  }
}


class _ConnectionSummary extends StatelessWidget {
  const _ConnectionSummary({required this.obd});
  final ObdProvider obd;

  @override
  Widget build(BuildContext context) {
    final live = obd.isRealMode;
    final connected = obd.isDeviceConnected;
    final mode = context.watch<ConnectionModeProvider>().mode;
    final transport = switch (mode) {
      ConnectionMode.classic => 'Bluetooth Classic',
      ConnectionMode.ble => 'Bluetooth BLE',
      ConnectionMode.wifi => 'Wi‑Fi TCP',
      ConnectionMode.usb => 'OTG USB',
    };
    final transportIcon = switch (mode) {
      ConnectionMode.classic => Icons.bluetooth_rounded,
      ConnectionMode.ble => Icons.bluetooth_rounded,
      ConnectionMode.wifi => Icons.wifi_rounded,
      ConnectionMode.usb => Icons.usb_rounded,
    };
    final text = live
        ? tx('{0}: ECU canlı', [transport])
        : connected
            ? tx('{0}: adaptör hazır', [transport])
            : tx('{0}: adaptör bekleniyor', [transport]);
    final status = live ? tx('CANLI') : connected ? tx('HAZIR') : tx('BAĞLI DEĞİL');

    return Container(
      height: 38,
      padding: const EdgeInsets.symmetric(horizontal: 11),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.accentBorder),
      ),
      child: Row(
        children: [
          Icon(
            live ? Icons.link_rounded : transportIcon,
            size: 15,
            color: live ? AppColors.success : AppColors.accentBright,
          ),
          const SizedBox(width: 7),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(color: Colors.white70, fontSize: 10.5, fontWeight: FontWeight.w700),
            ),
          ),
          Text(
            status,
            style: TextStyle(
              color: live ? AppColors.success : AppColors.accentBright,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _DiagnosticsBanner extends StatelessWidget {
  const _DiagnosticsBanner({required this.onTap});
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Ink(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: AppColors.vipGradient,
          border: Border.all(color: AppColors.accentBorder),
        ),
        child: Row(children: [
          ContainerDiagnosticsIcon(),
          SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(tx('AKILLI ARAÇ LAB'), style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, letterSpacing: .4)),
            SizedBox(height: 4),
            Text(tx('Akıllı tarama • canlı analiz • grafikler • teşhis raporu'), style: TextStyle(color: Colors.white60, fontSize: 11)),
          ])),
          Icon(Icons.arrow_forward_ios_rounded, color: AppColors.accentBright, size: 16),
        ]),
      ),
    );
  }
}

class ContainerDiagnosticsIcon extends StatelessWidget {
  const ContainerDiagnosticsIcon({super.key});
  @override
  Widget build(BuildContext context) => Container(
    width: 42, height: 42,
    decoration: BoxDecoration(color: AppColors.accentBright.withValues(alpha: .12), borderRadius: BorderRadius.circular(12)),
    child: const Icon(Icons.analytics_rounded, color: AppColors.accentBright),
  );
}
