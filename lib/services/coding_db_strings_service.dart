import 'dart:convert';
import 'package:flutter/services.dart' show rootBundle;

/// CarScannerMaui.dll'den çıkarılmış 913 coding özelliğini
/// (İngilizce + Türkçe çeviri) yükleyen servis.
///
/// codingDB_* resource anahtarlarını gerçek kullanıcı-dostu isimlerle eşler.
/// prettyResource() camelCase→boşluk dönüşümü yerine gerçek dize veritabanını kullanır.
class CodingDbStringsService {
  static const _path = 'assets/data/vag_recovered/codingdb_strings_v1.json';
  static Map<String, _CodingFeature>? _cache;
  static bool _loaded = false;

  /// Yükle (bir kere). İlk kullanımda çağırılır.
  static Future<void> ensureLoaded() async {
    if (_loaded) return;
    try {
      final raw = await rootBundle.loadString(_path);
      final root = jsonDecode(raw) as Map<String, dynamic>;
      final features = (root['features'] as List?) ?? [];
      final map = <String, _CodingFeature>{};
      for (final f in features) {
        if (f is! Map) continue;
        final id = '${f['id'] ?? ''}'.trim();
        if (id.isEmpty) continue;
        map[id] = _CodingFeature(
          nameEn: '${f['name_en'] ?? ''}'.trim(),
          nameTr: '${f['name_tr'] ?? ''}'.trim(),
          descEn: '${f['description_en'] ?? ''}'.trim(),
          descTr: '${f['description_tr'] ?? ''}'.trim(),
          innerDescEn: '${f['inner_description_en'] ?? ''}'.trim(),
          innerDescTr: '${f['inner_description_tr'] ?? ''}'.trim(),
          valueEn: '${f['value_en'] ?? ''}'.trim(),
          valueTr: '${f['value_tr'] ?? ''}'.trim(),
        );
      }
      _cache = map;
      _loaded = true;
    } catch (_) {
      _cache = {};
      _loaded = true;
    }
  }

  /// codingDB resource anahtarını (ör. "codingDB_ACBlowerSpeedAtStartUp_Name")
  /// lokalize edilmiş gerçek dize ile çöz.
  /// [locale] "tr" ise Türkçe, diğer her şey İngilizce döner.
  static String resolve(String resourceKey, {String locale = 'tr'}) {
    if (_cache == null || _cache!.isEmpty) return _fallbackPretty(resourceKey);

    // codingDB_XYZ_Name → featureId = XYZ, suffix = Name
    var key = resourceKey;
    if (key.startsWith('codingDB_')) key = key.substring(9);

    // Try known suffixes
    for (final suffix in ['InnerDescription', 'Description', 'Name']) {
      if (key.endsWith('_$suffix')) {
        final featureId = key.substring(0, key.length - suffix.length - 1);
        final feature = _cache![featureId];
        if (feature != null) {
          final val = _pickField(feature, suffix, locale);
          if (val.isNotEmpty) return val;
        }
        break;
      }
    }

    // Try as a value key
    final feature = _cache![key];
    if (feature != null) {
      final val = locale == 'tr' ? feature.valueTr : feature.valueEn;
      if (val.isNotEmpty) return val;
      final valFallback = locale == 'tr' ? feature.valueEn : feature.valueTr;
      if (valFallback.isNotEmpty) return valFallback;
      // Try name
      final name = locale == 'tr' ? feature.nameTr : feature.nameEn;
      if (name.isNotEmpty) return name;
    }

    return _fallbackPretty(resourceKey);
  }

  /// Özellik ID'sine göre isim al (ör. "ACBlowerSpeedAtStartUp" → "Başlangıçta A/C fan hızı")
  static String? getName(String featureId, {String locale = 'tr'}) {
    final f = _cache?[featureId];
    if (f == null) return null;
    final val = locale == 'tr' ? f.nameTr : f.nameEn;
    return val.isNotEmpty ? val : (locale == 'tr' ? f.nameEn : f.nameTr);
  }

  /// Özellik ID'sine göre açıklama al
  static String? getDescription(String featureId, {String locale = 'tr'}) {
    final f = _cache?[featureId];
    if (f == null) return null;
    final val = locale == 'tr' ? f.descTr : f.descEn;
    return val.isNotEmpty ? val : (locale == 'tr' ? f.descEn : f.descTr);
  }

  /// Özellik ID'sine göre iç açıklama al
  static String? getInnerDescription(String featureId, {String locale = 'tr'}) {
    final f = _cache?[featureId];
    if (f == null) return null;
    final val = locale == 'tr' ? f.innerDescTr : f.innerDescEn;
    return val.isNotEmpty ? val : (locale == 'tr' ? f.innerDescEn : f.innerDescTr);
  }

  /// Toplam yüklü özellik sayısı
  static int get featureCount => _cache?.length ?? 0;

  static String _pickField(_CodingFeature f, String suffix, String locale) {
    switch (suffix) {
      case 'Name':
        final v = locale == 'tr' ? f.nameTr : f.nameEn;
        return v.isNotEmpty ? v : (locale == 'tr' ? f.nameEn : f.nameTr);
      case 'Description':
        final v = locale == 'tr' ? f.descTr : f.descEn;
        return v.isNotEmpty ? v : (locale == 'tr' ? f.descEn : f.descTr);
      case 'InnerDescription':
        final v = locale == 'tr' ? f.innerDescTr : f.innerDescEn;
        return v.isNotEmpty ? v : (locale == 'tr' ? f.innerDescEn : f.innerDescTr);
      default:
        return '';
    }
  }

  static String _fallbackPretty(String input) {
    var text = input.trim();
    if (text.isEmpty) return '';
    text = text.replaceFirst(RegExp(r'^RES:'), '');
    text = text.replaceFirst(RegExp(r'^codingDB_opt_'), '');
    text = text.replaceFirst(RegExp(r'^codingDB_'), '');
    text = text.replaceFirst(RegExp(r'_Name$'), '');
    text = text.replaceFirst(RegExp(r'_Description$'), '');
    text = text.replaceFirst(RegExp(r'_InnerDescription$'), '');
    text = text.replaceAll('_', ' ');
    text = text.replaceAllMapped(
        RegExp(r'([a-z0-9])([A-Z])'), (m) => '${m[1]} ${m[2]}');
    return text.trim();
  }
}

class _CodingFeature {
  final String nameEn, nameTr;
  final String descEn, descTr;
  final String innerDescEn, innerDescTr;
  final String valueEn, valueTr;

  const _CodingFeature({
    required this.nameEn,
    required this.nameTr,
    required this.descEn,
    required this.descTr,
    required this.innerDescEn,
    required this.innerDescTr,
    required this.valueEn,
    required this.valueTr,
  });
}
