import 'dart:convert';
import 'package:flutter/services.dart' show rootBundle;
import 'package:otosinyal_obd2/models/coding_profile.dart';

/// Lokal asset dosyalarından CarCoding profil verilerini yükler.
///
/// `assets/data/coding/coding_index.json`  → marka/model/ECU dizini
/// `assets/data/coding/profiles/<id>.json` → tek ECU profili
/// `assets/data/coding/coding_categories.json` → kategori meta verisi
class CodingProfileService {
  CodingProfileService._();

  static List<CodingBrand>? _brandsCache;
  static Map<String, CodingCategory>? _categoriesCache;
  static final Map<String, CodingProfile> _profileCache = {};

  /// Tüm markaları yükler (index dosyasından).
  static Future<List<CodingBrand>> loadBrands() async {
    if (_brandsCache != null) return _brandsCache!;
    final raw = await rootBundle.loadString('assets/data/coding/coding_index.json');
    final json = jsonDecode(raw) as Map<String, dynamic>;
    final list = json['brands'] as List;
    _brandsCache = list
        .map((b) => CodingBrand.fromJson(b as Map<String, dynamic>))
        .toList()
      ..sort((a, b) => b.totalFeatures.compareTo(a.totalFeatures));
    return _brandsCache!;
  }

  /// Global kategori haritasını yükler.
  static Future<Map<String, CodingCategory>> loadCategories() async {
    if (_categoriesCache != null) return _categoriesCache!;
    final raw = await rootBundle.loadString('assets/data/coding/coding_categories.json');
    final json = jsonDecode(raw) as Map<String, dynamic>;
    _categoriesCache = json.map(
      (k, v) => MapEntry(k, CodingCategory.fromJson(v as Map<String, dynamic>)),
    );
    return _categoriesCache!;
  }

  /// Belirtilen profil ID ile ECU profilini yükler.
  static Future<CodingProfile> loadProfile(String profileId) async {
    if (_profileCache.containsKey(profileId)) return _profileCache[profileId]!;
    final raw = await rootBundle.loadString('assets/data/coding/profiles/$profileId.json');
    final json = jsonDecode(raw) as Map<String, dynamic>;
    final profile = CodingProfile.fromJson(json);
    _profileCache[profileId] = profile;
    return profile;
  }

  /// Belirli bir marka için modelleri döner.
  static Future<List<CodingModel>> modelsForBrand(String brandId) async {
    final brands = await loadBrands();
    final brand = brands.firstWhere(
      (b) => b.id == brandId,
      orElse: () => const CodingBrand(
        id: '', name: '', icon: '', modelCount: 0, totalFeatures: 0, models: [],
      ),
    );
    return brand.models;
  }

  /// VIN prefixi ile uyumlu modelleri arar.
  static Future<List<CodingBrand>> searchByText(String query) async {
    final brands = await loadBrands();
    final q = query.toLowerCase();
    return brands
        .where((b) =>
            b.name.toLowerCase().contains(q) ||
            b.models.any((m) => m.name.toLowerCase().contains(q)))
        .toList();
  }

  /// Önbelleği temizler (hafıza tasarrufu).
  static void clearCache() {
    _brandsCache = null;
    _categoriesCache = null;
    _profileCache.clear();
  }
}
