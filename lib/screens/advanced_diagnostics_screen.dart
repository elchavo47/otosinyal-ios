import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/app_colors.dart';
import '../providers/obd_provider.dart';
import '../providers/garage_provider.dart';
import '../providers/dtc_history_provider.dart';
import '../providers/maintenance_provider.dart';
import '../services/diagnostic_report_service.dart';
import '../services/oem_vehicle_support.dart';
import 'smart_diagnostic_tools_screen.dart';
import 'unit_scan_screen.dart';
import 'multi_live_recording_screen.dart';
import '../widget/live_data/live_metric_panel.dart';
import 'package:otosinyal_obd2/l10n/tx.dart';

class AdvancedDiagnosticsScreen extends StatelessWidget {
  const AdvancedDiagnosticsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final obd = context.watch<ObdProvider>();
    final vehicle = context.watch<GarageProvider>().activeVehicle;
    final history = context.watch<DtcHistoryProvider>().forVehicle(vehicle?.id);
    final live = obd.isRealMode || obd.isDemoMode;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: const Color(0xFF080808),
        elevation: 0,
        title: Text(tx('Canlı Teşhis'), style: const TextStyle(fontWeight: FontWeight.w600)),
        actions: [
          IconButton(
            tooltip: tx('Verileri Yenile'),
            onPressed: live ? () => context.read<ObdProvider>().refreshAdvancedDiagnostics() : null,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: !live
          ? const _EmptyState()
          : RefreshIndicator(
              onRefresh: () => context.read<ObdProvider>().refreshAdvancedDiagnostics(),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 30),
                children: [
                  if (obd.isDemoMode) ...[
                    const _DemoModeBanner(),
                    const SizedBox(height: 10),
                  ],

                  // === CANLI DEĞERLER — ANA ODAK ===
                  _LiveHeader(obd: obd),
                  const SizedBox(height: 8),
                  LiveMetricPanel(obd: obd),
                  const SizedBox(height: 6),
                  _InfoPanel(text: tx('{0} kullanılabilir canlı veri kanalı algılandı. Desteklenmeyen PID\'ler varsayılan olarak gizlenir.', [obd.supportedPidCount])),

                  // === HIZLI ERİŞİM — 3 BUTON ===
                  const SizedBox(height: 14),
                  _QuickActionRow(obd: obd),

                  // === AKILLI UYARILAR ===
                  if (obd.healthWarnings.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    _SectionTitle(tx('UYARILAR')),
                    ...obd.healthWarnings.map((w) => _WarningTile(text: w)),
                  ],

                  // === ARAÇ + SİSTEM BİLGİLERİ — KATLANIR ===
                  const SizedBox(height: 14),
                  _CollapsibleSection(
                    title: tx('Tarama & Araç Bilgileri'),
                    subtitle: tx('Tam tarama, VIN, OEM keşfi, sağlık puanı'),
                    initiallyExpanded: false,
                    children: [
                      _DiagnosticModeCard(obd: obd),
                      const SizedBox(height: 10),
                      _VinDetectionCard(obd: obd),
                      const SizedBox(height: 10),
                      _HealthScoreCard(obd: obd),
                      const SizedBox(height: 10),
                      _VehicleOemSupportCard(vehicle: vehicle, obd: obd),
                    ],
                  ),
                  const SizedBox(height: 8),
                  _CollapsibleSection(
                    title: tx('Gelişmiş Araçlar'),
                    subtitle: tx('OEM detayları, bakım, Smart Lab'),
                    initiallyExpanded: false,
                    children: [
                      _OemDiagnosticCard(obd: obd),
                      const SizedBox(height: 10),
                      const _MaintenanceCard(),
                      const SizedBox(height: 10),
                      _AdapterQualityCard(obd: obd),
                      const SizedBox(height: 10),
                      const SmartDiagnosticHub(),
                    ],
                  ),

                  // === GEÇMİŞ ===
                  if (history.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    _SectionTitle(tx('DTC GEÇMİŞİ')),
                    ...history.take(5).map((e) => _HistoryTile(
                          date: e.scannedAt,
                          total: e.stored.length + e.pending.length + e.permanent.length,
                          milOn: e.milOn,
                        )),
                  ],

                  // === PDF RAPORU ===
                  if (vehicle != null) ...[
                    const SizedBox(height: 14),
                    SizedBox(
                      height: 48,
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () async {
                          final messenger = ScaffoldMessenger.of(context);
                          try {
                            await DiagnosticReportService.createAndShare(vehicle: vehicle, obd: obd);
                          } catch (_) {
                            messenger.showSnackBar(SnackBar(content: Text(tx('PDF raporu oluşturulamadı.'))));
                          }
                        },
                        icon: const Icon(Icons.picture_as_pdf_rounded),
                        label: Text(tx('PDF TEŞHİS RAPORU'), style: const TextStyle(fontWeight: FontWeight.w700)),
                      ),
                    ),
                  ],
                ],
              ),
            ),
    );
  }
}

/// Canlı değerlerin üstünde kompakt durum satırı
class _LiveHeader extends StatelessWidget {
  const _LiveHeader({required this.obd});
  final ObdProvider obd;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Color(0xFF1D090B), Color(0xFF0D0D0D)]),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.accentBorder),
      ),
      child: Row(children: [
        Container(
          width: 8, height: 8,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.success,
            boxShadow: [BoxShadow(color: AppColors.success.withValues(alpha: .5), blurRadius: 8)],
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            obd.detectedBrand != null
                ? tx('{0} • {1}', [obd.detectedBrand!, obd.protocolName ?? 'OBD-II'])
                : tx('ECU canlı • {0}', [obd.protocolName ?? 'OBD-II']),
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13),
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: AppColors.success.withValues(alpha: .1),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppColors.success.withValues(alpha: .4)),
          ),
          child: Text(tx('CANLI'), style: const TextStyle(color: AppColors.success, fontSize: 10, fontWeight: FontWeight.w900)),
        ),
      ]),
    );
  }
}

/// 3 hızlı erişim butonu — kompakt
class _QuickActionRow extends StatelessWidget {
  const _QuickActionRow({required this.obd});
  final ObdProvider obd;

  @override
  Widget build(BuildContext context) => Row(children: [
    Expanded(child: _QuickAction(
      icon: Icons.radar_rounded,
      label: tx('TAM TARAMA'),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const UnitScanScreen()),
      ),
    )),
    const SizedBox(width: 8),
    Expanded(child: _QuickAction(
      icon: Icons.multiline_chart_rounded,
      label: tx('GRAFİK'),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const MultiLiveRecordingScreen()),
      ),
    )),
    const SizedBox(width: 8),
    Expanded(child: _QuickAction(
      icon: Icons.tune_rounded,
      label: tx('ANALİZ'),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const VehicleAnalyzerScreen()),
      ),
    )),
  ]);
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Material(
    color: const Color(0xFF1A1D22),
    borderRadius: BorderRadius.circular(14),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        height: 64,
        padding: const EdgeInsets.symmetric(horizontal: 4),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.white12),
        ),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(icon, color: AppColors.accentBright, size: 22),
          const SizedBox(height: 6),
          Text(label, maxLines: 1, overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.w800, letterSpacing: .2)),
        ]),
      ),
    ),
  );
}

/// Katlanabilir bölüm — modern stil
class _CollapsibleSection extends StatelessWidget {
  const _CollapsibleSection({
    required this.title,
    required this.subtitle,
    required this.children,
    this.initiallyExpanded = false,
  });
  final String title, subtitle;
  final List<Widget> children;
  final bool initiallyExpanded;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surfaceContainer,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: Colors.white.withValues(alpha: .06)),
    ),
    child: ExpansionTile(
      initiallyExpanded: initiallyExpanded,
      tilePadding: const EdgeInsets.symmetric(horizontal: 14),
      childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
      shape: const Border(),
      collapsedShape: const Border(),
      title: Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13)),
      subtitle: Text(subtitle, style: const TextStyle(color: Colors.white54, fontSize: 10)),
      children: children,
    ),
  );
}

// ─── Mevcut widget'lar (sadeleştirilmiş) ───

class _DiagnosticModeCard extends StatelessWidget {
  const _DiagnosticModeCard({required this.obd}); final ObdProvider obd;
  @override Widget build(BuildContext context){
    final busy=obd.isFullScanning||obd.isReadingCodes;
    return Container(
      padding:const EdgeInsets.all(13),
      decoration:BoxDecoration(color:Theme.of(context).colorScheme.surfaceContainer,borderRadius:BorderRadius.circular(16),border:Border.all(color:Colors.white.withValues(alpha:.08))),
      child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Text(tx('TEŞHİS MODU'),style:const TextStyle(color:Colors.white,fontSize:12,fontWeight:FontWeight.w700)),
        const SizedBox(height:4),
        Text(tx('Hızlı Kontrol günlük kullanım içindir. Tam ECU Taraması VIN, DTC, readiness, freeze-frame, Mode 06 ve OEM keşfini birlikte çalıştırır.'),style:const TextStyle(color:Colors.white54,fontSize:11,height:1.35)),
        const SizedBox(height:10),
        Row(children:[
          Expanded(child:OutlinedButton.icon(onPressed:busy?null:()async{final o=context.read<ObdProvider>();await o.readTroubleCodes();await o.readReadiness();await o.refreshAdvancedDiagnostics();},icon:const Icon(Icons.bolt_rounded),label:Text(obd.isReadingCodes?tx('KONTROL...'):tx('HIZLI KONTROL'),style:const TextStyle(fontWeight:FontWeight.w700,fontSize:10)))),
          const SizedBox(width:8),
          Expanded(child:FilledButton.icon(onPressed:busy?null:()=>context.read<ObdProvider>().runFullVehicleScan(),icon:obd.isFullScanning?const SizedBox(width:16,height:16,child:CircularProgressIndicator(strokeWidth:2,color:Colors.white)):const Icon(Icons.radar_rounded),label:Text(obd.isFullScanning?'TARANIYOR...':tx('TAM ECU TARAMASI'),style:const TextStyle(fontWeight:FontWeight.w700,fontSize:10)))),
        ]),
      ]),
    );
  }
}

class _DemoModeBanner extends StatelessWidget {
  const _DemoModeBanner();
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(
      color: const Color(0xFF23170A),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: Colors.amber.withValues(alpha: .45)),
    ),
    child: Row(children: [
      const Icon(Icons.science_rounded, color: Colors.amber, size: 18),
      const SizedBox(width: 8),
      Expanded(child: Text(tx('DEMO MODU — Araç gerekmeden test ediyorsun. Tüm değerler simülasyondur.'), style: const TextStyle(color: Colors.white70, fontSize: 11))),
    ]),
  );
}

class _VehicleOemSupportCard extends StatelessWidget {
  const _VehicleOemSupportCard({required this.vehicle, required this.obd});
  final dynamic vehicle;
  final ObdProvider obd;

  @override
  Widget build(BuildContext context) {
    if (vehicle == null) {
      return _InfoPanel(text: tx('Araç profili VIN üzerinden otomatik oluşturulur.'));
    }
    final eligible = OemVehicleSupport.isEligible(vehicle);
    final group = OemVehicleSupport.groupFor(vehicle.brand);
    final ecuConfirmed = obd.oemDiscovery.identities.any((e) => e.supported) && obd.oemDiscovery.respondingCanIds.isNotEmpty;
    final turboTarget = obd.supportsCommandedBoost && obd.commandedBoostAbsKpa != null;
    final turboActual = (obd.actualBoostGaugeBarPid70 ?? obd.boostGaugeBar) != null;
    final egr = obd.supportsEgrData;
    final rail = obd.supportsFuelRailPressure;
    final dpf = obd.supportsGenericDpfData;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: eligible ? AppColors.accentBorder : Colors.white12),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(eligible ? Icons.verified_user_rounded : Icons.directions_car_rounded, color: eligible ? AppColors.accentBright : Colors.white38, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text(vehicle.displayName, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13))),
        ]),
        const SizedBox(height: 6),
        Text(eligible ? tx('GELİŞMİŞ TEŞHİS ADAYI • {0}', [group ?? vehicle.brand]) : tx('STANDART OBD DESTEĞİ'), style: TextStyle(color: eligible ? AppColors.accentBright : Colors.white54, fontWeight: FontWeight.w700, fontSize: 10)),
        if (eligible) ...[
          const SizedBox(height: 10),
          Wrap(spacing: 6, runSpacing: 6, children: [
            _FeaturePill(label: tx('Turbo hedef'), active: turboTarget),
            _FeaturePill(label: tx('Turbo gerçek'), active: turboActual),
            _FeaturePill(label: tx('Yakıt basıncı'), active: rail),
            _FeaturePill(label: tx('EGR analizi'), active: egr),
            _FeaturePill(label: tx('DPF verileri'), active: dpf),
          ]),
        ],
      ]),
    );
  }
}

class _FeaturePill extends StatelessWidget {
  const _FeaturePill({required this.label, required this.active});
  final String label;
  final bool active;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
    decoration: BoxDecoration(color: active ? const Color(0xFF10271A) : const Color(0xFF181818), borderRadius: BorderRadius.circular(20), border: Border.all(color: active ? AppColors.success.withValues(alpha: .45) : Colors.white10)),
    child: Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(active ? Icons.check_circle_rounded : Icons.lock_clock_rounded, color: active ? AppColors.success : Colors.white30, size: 12),
      const SizedBox(width: 5),
      Text(label, style: TextStyle(color: active ? Colors.white : Colors.white54, fontSize: 10, fontWeight: FontWeight.w600)),
    ]),
  );
}

class _OemDiagnosticCard extends StatelessWidget {
  const _OemDiagnosticCard({required this.obd});
  final ObdProvider obd;
  @override
  Widget build(BuildContext context) {
    final o=obd.oemDiscovery;
    final supported=o.identities.where((e)=>e.supported).toList();
    return Container(
      padding:const EdgeInsets.all(14),
      decoration:BoxDecoration(color:Theme.of(context).colorScheme.surfaceContainer,borderRadius:BorderRadius.circular(14),border:Border.all(color:Theme.of(context).colorScheme.outlineVariant)),
      child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Row(children:[const Icon(Icons.hub_rounded,color:AppColors.accentBright,size:20),const SizedBox(width:8),Expanded(child:Text(tx('ARAÇ SİSTEMLERİ'),style:const TextStyle(color:Colors.white,fontWeight:FontWeight.w700,fontSize:13))),IconButton(tooltip:tx('Yeniden keşfet'),onPressed:obd.isOemScanning?null:()=>context.read<ObdProvider>().runOemDiscovery(),icon:obd.isOemScanning?const SizedBox(width:16,height:16,child:CircularProgressIndicator(strokeWidth:2)):const Icon(Icons.refresh_rounded,size:19))]),
        Text(o.catalogName != null ? tx('Aracınıza uygun gelişmiş teşhis desteği hazır.') : tx('Araç tanındığında desteklenen sistemler otomatik belirlenir.'),style:const TextStyle(color:Colors.white54,fontSize:10,height:1.35)),
        if(o.catalogName!=null)...[
          const SizedBox(height:9),
          Wrap(spacing:6,runSpacing:6,children:[
            _ScanChip(label:tx('Motor sistemi'),value:o.respondingCanIds.isNotEmpty?tx('BULUNDU'):'TARANACAK'),
            _ScanChip(label:tx('Araç kimliği'),value:supported.isNotEmpty?tx('OKUNDU'):'TARANACAK'),
            _ScanChip(label:tx('Gelişmiş teşhis'),value:tx('HAZIR')),
          ]),
        ],
        if(o.respondingCanIds.isNotEmpty)...[const SizedBox(height:9),Text(tx('Araç kontrol üniteleriyle iletişim kuruldu.'),style:const TextStyle(color:AppColors.success,fontSize:11,fontWeight:FontWeight.w600))],
        if(o.identities.isNotEmpty)...[
          const SizedBox(height:9),
          ...o.identities.map((e)=>Padding(padding:const EdgeInsets.only(bottom:5),child:Row(crossAxisAlignment:CrossAxisAlignment.start,children:[Icon(e.supported?Icons.check_circle_rounded:Icons.remove_circle_outline_rounded,color:e.supported?AppColors.success:Colors.white24,size:15),const SizedBox(width:7),Expanded(child:Text('${e.label}\n${e.supported?e.value:(e.error ?? 'Desteklenmiyor')}',style:TextStyle(color:e.supported?Colors.white70:Colors.white54,fontSize:11,height:1.3,fontWeight:e.supported?FontWeight.w700:FontWeight.w400)))]))),
        ],
      ]),
    );
  }
}

class _ScanChip extends StatelessWidget { const _ScanChip({required this.label,required this.value}); final String label,value; @override Widget build(BuildContext context)=>Container(padding:const EdgeInsets.symmetric(horizontal:9,vertical:6),decoration:BoxDecoration(color:const Color(0xFF171313),borderRadius:BorderRadius.circular(20),border:Border.all(color:const Color(0xFF382629))),child:Text('$label  $value',style:const TextStyle(color:Colors.white70,fontSize:11,fontWeight:FontWeight.w600))); }

class _HealthScoreCard extends StatelessWidget {
  const _HealthScoreCard({required this.obd}); final ObdProvider obd;
  @override Widget build(BuildContext context) { final score = obd.vehicleHealthScore; final color = score >= 85 ? AppColors.success : score >= 65 ? Colors.amber : AppColors.danger; return Container(padding:const EdgeInsets.all(14),decoration:BoxDecoration(color:Theme.of(context).colorScheme.surfaceContainer,borderRadius:BorderRadius.circular(14),border:Border.all(color:color.withValues(alpha:.45))),child:Row(children:[SizedBox(width:56,height:56,child:Stack(alignment:Alignment.center,children:[CircularProgressIndicator(value:score/100,strokeWidth:5,color:color,backgroundColor:Colors.white10),Text(score==0?'--':'$score',style:TextStyle(color:color,fontWeight:FontWeight.w700,fontSize:16))])),const SizedBox(width:12),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(tx('SAĞLIK PUANI'),style:const TextStyle(color:Colors.white,fontWeight:FontWeight.w700,fontSize:12)),const SizedBox(height:4),Text(obd.vehicleHealthLabel,style:TextStyle(color:color,fontWeight:FontWeight.w700,fontSize:12)),const SizedBox(height:2),Text(obd.healthWarnings.isEmpty?tx('Belirgin uyarı yok.'):tx('{0} kontrol noktası dikkat istiyor.', [obd.healthWarnings.length]),style:const TextStyle(color:Colors.white54,fontSize:10))]))])); }
}

class _AdapterQualityCard extends StatelessWidget {
  const _AdapterQualityCard({required this.obd}); final ObdProvider obd;
  @override Widget build(BuildContext context) {final result=obd.adapterQuality;final score=result?.score;final color=score==null?AppColors.textMuted:score>=80?AppColors.success:score>=55?AppColors.warning:AppColors.danger;return Container(padding:const EdgeInsets.all(13),decoration:BoxDecoration(color:Theme.of(context).colorScheme.surfaceContainer,borderRadius:BorderRadius.circular(13),border:Border.all(color:Theme.of(context).colorScheme.outlineVariant)),child:Row(children:[Container(width:40,height:40,alignment:Alignment.center,decoration:BoxDecoration(color:color.withValues(alpha:.13),borderRadius:BorderRadius.circular(12)),child:Text(score?.toString()??'--',style:TextStyle(color:color,fontWeight:FontWeight.w700,fontSize:14))),const SizedBox(width:10),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(tx('ADAPTÖR KALİTESİ'),style:const TextStyle(fontWeight:FontWeight.w700,fontSize:11)),Text(result==null?tx('Hız ve paket kaybı testi'):'${result.verdict} • ${result.averageMs} ms',style:TextStyle(color:Theme.of(context).colorScheme.onSurfaceVariant,fontSize:11))])),SizedBox(height:32,child:OutlinedButton(onPressed:obd.isAdapterTesting?null:()=>context.read<ObdProvider>().testAdapterQuality(),child:Text(obd.isAdapterTesting?'TEST...':tx('TEST'),style:const TextStyle(fontSize:11,fontWeight:FontWeight.w700))))]));}
}

class _MaintenanceCard extends StatelessWidget {
  const _MaintenanceCard();
  @override Widget build(BuildContext context) { final provider=context.watch<MaintenanceProvider>(); final due=provider.dueItems; return Container(padding:const EdgeInsets.all(13),decoration:BoxDecoration(color:Theme.of(context).colorScheme.surfaceContainer,borderRadius:BorderRadius.circular(13),border:Border.all(color:due.isEmpty?Theme.of(context).colorScheme.outlineVariant:Colors.amber.withValues(alpha:.45))),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Row(children:[const Icon(Icons.build_circle_outlined,color:AppColors.accentBright,size:21),const SizedBox(width:9),Expanded(child:Text(tx('BAKIM'),style:const TextStyle(color:Colors.white,fontWeight:FontWeight.w700,fontSize:11))),Text(due.isEmpty?tx('GÜNCEL'):tx('{0} GECİKTİ', [due.length]),style:TextStyle(color:due.isEmpty?AppColors.success:Colors.amber,fontWeight:FontWeight.w700,fontSize:11))]),const SizedBox(height:8),...provider.items.take(3).map((item)=>Row(children:[Icon(item.isDue?Icons.warning_amber_rounded:Icons.check_circle_outline_rounded,color:item.isDue?Colors.amber:AppColors.success,size:15),const SizedBox(width:7),Expanded(child:Text(item.displayTitle,style:const TextStyle(color:Colors.white70,fontSize:10))),if(item.isDue) TextButton(onPressed:()=>context.read<MaintenanceProvider>().complete(item.id),child:Text(tx('TAMAM'),style:const TextStyle(fontSize:11,fontWeight:FontWeight.w700))) ]))])); }
}

class _VinDetectionCard extends StatelessWidget {
  const _VinDetectionCard({required this.obd});
  final ObdProvider obd;
  @override Widget build(BuildContext context) {
    final vin=obd.detectedVin;
    final found=vin!=null&&vin.length==17;
    return Container(padding:const EdgeInsets.all(12),decoration:BoxDecoration(color:Theme.of(context).colorScheme.surfaceContainer,borderRadius:BorderRadius.circular(14),border:Border.all(color:found?AppColors.success.withValues(alpha:.35):Colors.white12)),child:Row(children:[
      Icon(found?Icons.verified_rounded:Icons.manage_search_rounded,color:found?AppColors.success:Colors.white38,size:22),
      const SizedBox(width:10),
      Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(found?(obd.detectedBrand??tx('Marka belirlenemedi')):tx('VIN otomatik aranıyor'),style:const TextStyle(color:Colors.white,fontSize:12,fontWeight:FontWeight.w700)),const SizedBox(height:3),Text(found?vin!:tx('Mode 09 ve UDS F190 sırasıyla denenir'),maxLines:1,overflow:TextOverflow.ellipsis,style:TextStyle(color:Colors.white54,fontSize:10,letterSpacing:found?0.7:0))])),
      Container(padding:const EdgeInsets.symmetric(horizontal:7,vertical:4),decoration:BoxDecoration(color:(found?AppColors.success:Colors.amber).withValues(alpha:.10),borderRadius:BorderRadius.circular(16),border:Border.all(color:(found?AppColors.success:Colors.amber).withValues(alpha:.35))),child:Text(found?'OK':tx('...'),style:TextStyle(color:found?AppColors.success:Colors.amber,fontSize:10,fontWeight:FontWeight.w700))),
    ]));
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text); final String text;
  @override Widget build(BuildContext context) => Padding(padding: const EdgeInsets.only(bottom: 8, left: 2), child: Text(text, style: const TextStyle(color: AppColors.accentBright, fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: .7)));
}

class _WarningTile extends StatelessWidget { const _WarningTile({required this.text}); final String text; @override Widget build(BuildContext context) => Container(margin: const EdgeInsets.only(bottom: 7), padding: const EdgeInsets.all(11), decoration: BoxDecoration(color: AppColors.danger.withValues(alpha: .08), borderRadius: BorderRadius.circular(10), border: Border.all(color: AppColors.danger.withValues(alpha: .35))), child: Row(children:[const Icon(Icons.warning_amber_rounded,color:AppColors.danger,size:18),const SizedBox(width:8),Expanded(child:Text(text,style:const TextStyle(color:Colors.white70,fontSize:11,fontWeight:FontWeight.w700)))])); }
class _InfoPanel extends StatelessWidget { const _InfoPanel({required this.text}); final String text; @override Widget build(BuildContext context)=>Container(padding:const EdgeInsets.all(12),decoration:BoxDecoration(color:Theme.of(context).colorScheme.surfaceContainer,borderRadius:BorderRadius.circular(10),border:Border.all(color:Theme.of(context).colorScheme.outlineVariant)),child:Text(text,style:TextStyle(color:Theme.of(context).colorScheme.onSurfaceVariant,fontSize:11))); }
class _HistoryTile extends StatelessWidget { const _HistoryTile({required this.date,required this.total,required this.milOn}); final DateTime date; final int total; final bool? milOn; @override Widget build(BuildContext context)=>Container(margin:const EdgeInsets.only(bottom:7),padding:const EdgeInsets.symmetric(horizontal:12,vertical:10),decoration:BoxDecoration(color:const Color(0xFF101010),borderRadius:BorderRadius.circular(10),border:Border.all(color:const Color(0xFF282222))),child:Row(children:[const Icon(Icons.history_rounded,color:AppColors.accentBright,size:18),const SizedBox(width:9),Expanded(child:Text('${date.day.toString().padLeft(2,'0')}.${date.month.toString().padLeft(2,'0')}.${date.year}  ${date.hour.toString().padLeft(2,'0')}:${date.minute.toString().padLeft(2,'0')}',style:const TextStyle(color:Colors.white70,fontSize:11))),Text(tx('{0} kod', [total]),style:const TextStyle(color:Colors.white,fontWeight:FontWeight.w700,fontSize:11)),const SizedBox(width:8),Icon(milOn==true?Icons.error_rounded:Icons.check_circle_rounded,color:milOn==true?AppColors.danger:AppColors.success,size:16)])); }
class _EmptyState extends StatelessWidget { const _EmptyState(); @override Widget build(BuildContext context)=>Center(child:Padding(padding:const EdgeInsets.all(28),child:Column(mainAxisSize:MainAxisSize.min,children:[const Icon(Icons.link_rounded,color:AppColors.accentBright,size:54),const SizedBox(height:12),Text(tx('Önce OBD bağlantısını kur'),textAlign:TextAlign.center,style:const TextStyle(color:Colors.white,fontWeight:FontWeight.w700,fontSize:16)),const SizedBox(height:7),Text(tx('Bağlantı kurulduğunda VIN otomatik okunur; canlı sensörler ve gelişmiş teşhis aynı ekranda açılır.'),textAlign:TextAlign.center,style:const TextStyle(color:Color(0x73FFFFFF),fontSize:12))]))); }
