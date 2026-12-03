import 'package:flutter/material.dart';
import '../core/app_colors.dart';
import '../services/recovered_vag_adaptation_service.dart';
import '../services/coding_db_strings_service.dart';
import 'recovered_vag_adaptations_screen.dart';
import 'vag_long_coding_screen.dart';
import 'coding_history_screen.dart';
import 'package:otosinyal_obd2/l10n/tx.dart';

class CodingScreen extends StatefulWidget {
  const CodingScreen({super.key});
  @override State<CodingScreen> createState() => _CodingScreenState();
}

class _CodingScreenState extends State<CodingScreen> {
  @override
  void initState() {
    super.initState();
    CodingDbStringsService.ensureLoaded();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(tx('Kodlama ve Servis'), style: TextStyle(fontWeight: FontWeight.w700))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 28),
        children: [
          Container(
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(color: Theme.of(context).colorScheme.surfaceContainer,borderRadius:BorderRadius.circular(16),border:Border.all(color:AppColors.accentBorder)),
            child: Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
              Text(tx('VAG PLATFORMUNU SEÇ'),style:TextStyle(color:AppColors.accentBright,fontSize:12,fontWeight:FontWeight.w700,letterSpacing:.7)),
              SizedBox(height:5),
              Text(tx('Araç modeli seçmek zorunda değilsin. Platformu seç; ardından kodlamalar eski motordaki gibi bölümlere ayrılır.'),style:TextStyle(color:Colors.white54,fontSize: 11,height:1.4)),
            ]),
          ),
          const SizedBox(height:12),
          Container(
            margin: const EdgeInsets.only(bottom:10),
            decoration: BoxDecoration(color:AppColors.accentBright.withValues(alpha:.10),borderRadius:BorderRadius.circular(15),border:Border.all(color:AppColors.accentBright.withValues(alpha:.45))),
            child: ListTile(
              onTap:()=>Navigator.of(context).push(MaterialPageRoute(builder:(_)=>const VagLongCodingScreen())),
              leading:const Icon(Icons.memory_rounded,color:AppColors.accentBright),
              title:Text(tx('VAG LONG CODING • GERÇEK ECU'),style:TextStyle(fontSize:12,fontWeight:FontWeight.w900)),
              subtitle:Text(tx('0x0600 oku • byte/bit düzenle • otomatik yedek • 0x2E yaz • doğrula • gerekirse rollback'),style:TextStyle(fontSize: 11,color:Colors.white60)),
              trailing:const Icon(Icons.chevron_right_rounded,color:AppColors.accentBright),
            ),
          ),
          Container(
            margin: const EdgeInsets.only(bottom:12),
            decoration: BoxDecoration(color:Theme.of(context).colorScheme.surfaceContainer,borderRadius:BorderRadius.circular(14),border:Border.all(color:Theme.of(context).colorScheme.outlineVariant)),
            child: ListTile(
              onTap:()=>Navigator.of(context).push(MaterialPageRoute(builder:(_)=>const CodingHistoryScreen())),
              leading:const Icon(Icons.history_rounded,color:Colors.white70),
              title:Text(tx('Kodlama Yedekleri / Geri Alma'),style:TextStyle(fontSize:11,fontWeight:FontWeight.w800)),
              subtitle:Text(tx('Yazma öncesi alınan VIN + ECU kimlikli yedekleri gör ve doğrulanmış değere geri dön.'),style:TextStyle(fontSize: 11,color:Colors.white54)),
              trailing:const Icon(Icons.chevron_right_rounded),
            ),
          ),
          ...RecoveredVagAdaptationService.supportedPlatforms.map((p)=>_PlatformTile(platform:p,onTap:()=>Navigator.of(context).push(MaterialPageRoute(builder:(_)=>RecoveredVagAdaptationsScreen(initialPlatform:p))))),
        ],
      ),
    );
  }
}

class _PlatformTile extends StatelessWidget {
  const _PlatformTile({required this.platform,required this.onTap});
  final String platform; final VoidCallback onTap;
  String get subtitle => switch(platform){
    'MQB'=>tx('Golf 7/8, A3 8V/8Y, Octavia 3, Leon 5F, Polo 6, T-Roc, Tiguan 2 ve MQB ailesi'),
    'MLB-A4B9'=>tx('Audi A4 B9, A5 B9, Q5 80A, A7 4K8, A6 4K, Q7 4M, Q8, Touareg 3 CR'),
    'PQ26'=>tx('Polo Mk5 FL (6C), Fabia Mk3 (NJ), Rapid 2017–2019'),
    'PQ26-NEW-RAPID-2020'=>tx('Yeni Rapid 2020+, Polo Sedan 2020+ (MY 2020/2021/2022-)'),
    'PQ35'=>tx('Golf 5/6, Passat B6/B7, Tiguan 1, Touran, Jetta 5, Scirocco, EOS'),
    'MEB'=>tx('ID.3, ID.4, ID.5, ID.Buzz, Q4 e-tron, Enyaq, Cupra Born'),
    'MQB-CAMERA-FUSION'=>tx('MQB kamera / fusion özel işlemleri'),
    'MQB-SWAP-CUSTOM-CODING'=>tx('MQB SWaP / özel kodlama'),
    'FABIANJ'=>tx('Škoda Fabia NJ (2015+) • PQ26 + ESP 9.0i'),
    'TNFFL'=>tx('VW Touareg NF FL (2015–2018) • Sınırlı UDS kodlama'),
    'TIGUAN1FL'=>tx('VW Tiguan I FL (2013–2018) • Sınırlı UDS kodlama'),
    'YETI'=>tx('Škoda Yeti • PQ35 tabanlı platform'),
    'Q7MQ8'=>tx('Audi Q7 4M (2016+), Q8, SQ7, SQ8 • MQB/MLB üst platform'),
    _=>tx('Kurtarılan VAG kodlama kataloğu')};
  @override Widget build(BuildContext context)=>Container(
    margin:const EdgeInsets.only(bottom:9),
    decoration:BoxDecoration(color:Theme.of(context).colorScheme.surfaceContainer,borderRadius:BorderRadius.circular(14),border:Border.all(color:Theme.of(context).colorScheme.outlineVariant)),
    child:ListTile(onTap:onTap,contentPadding:const EdgeInsets.symmetric(horizontal:14,vertical:6),leading:Container(width:42,height:42,decoration:BoxDecoration(color:AppColors.accentBright.withValues(alpha:.10),borderRadius:BorderRadius.circular(12)),child:const Icon(Icons.hub_rounded,color:AppColors.accentBright)),title:Text(platform,style:const TextStyle(fontWeight:FontWeight.w700,fontSize:13)),subtitle:Text(subtitle,style:const TextStyle(color:Colors.white54,fontSize: 11)),trailing:const Icon(Icons.chevron_right_rounded,color:AppColors.accentBright)));
}
