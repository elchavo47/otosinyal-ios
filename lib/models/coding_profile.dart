/// CarCoding profil veri modelleri — tüm markalar için ortak yapı.
///
/// Profil JSON'ları `assets/data/coding/profiles/` altında tutulur;
/// index dosyası `assets/data/coding/coding_index.json`.

class CodingBrand {
  final String id;
  final String name;
  final String icon;
  final int modelCount;
  final int totalFeatures;
  final List<CodingModel> models;

  const CodingBrand({
    required this.id,
    required this.name,
    required this.icon,
    required this.modelCount,
    required this.totalFeatures,
    required this.models,
  });

  factory CodingBrand.fromJson(Map<String, dynamic> j) => CodingBrand(
        id: j['id'] as String? ?? '',
        name: j['name'] as String? ?? '',
        icon: j['icon'] as String? ?? 'directions_car',
        modelCount: j['model_count'] as int? ?? 0,
        totalFeatures: j['total_features'] as int? ?? 0,
        models: (j['models'] as List?)
                ?.map((m) => CodingModel.fromJson(m as Map<String, dynamic>))
                .toList() ??
            [],
      );
}

class CodingModel {
  final String id;
  final String name;
  final int ecuCount;
  final int totalFeatures;
  final List<CodingEcuRef> ecus;

  const CodingModel({
    required this.id,
    required this.name,
    required this.ecuCount,
    required this.totalFeatures,
    required this.ecus,
  });

  factory CodingModel.fromJson(Map<String, dynamic> j) => CodingModel(
        id: j['id'] as String? ?? '',
        name: j['name'] as String? ?? '',
        ecuCount: j['ecu_count'] as int? ?? 0,
        totalFeatures: j['total_features'] as int? ?? 0,
        ecus: (j['ecus'] as List?)
                ?.map((e) => CodingEcuRef.fromJson(e as Map<String, dynamic>))
                .toList() ??
            [],
      );
}

class CodingEcuRef {
  final String profileId;
  final String ecu;
  final int featureCount;
  final String canAddress;
  final bool writable;

  const CodingEcuRef({
    required this.profileId,
    required this.ecu,
    required this.featureCount,
    required this.canAddress,
    required this.writable,
  });

  factory CodingEcuRef.fromJson(Map<String, dynamic> j) => CodingEcuRef(
        profileId: j['profile_id'] as String? ?? '',
        ecu: j['ecu'] as String? ?? '',
        featureCount: j['feature_count'] as int? ?? 0,
        canAddress: j['can_address'] as String? ?? '',
        writable: j['writable'] as bool? ?? false,
      );
}

/// Tam profil — ECU'nun tüm kodlama feature'ları.
class CodingProfile {
  final String vehicleSeries;
  final String make;
  final String canAddress;
  final String canResponse;
  final String addressing;
  final bool writable;
  final int featureCount;
  final List<CodingFeature> features;
  final Map<String, CodingCategory> categories;

  const CodingProfile({
    required this.vehicleSeries,
    required this.make,
    required this.canAddress,
    required this.canResponse,
    required this.addressing,
    required this.writable,
    required this.featureCount,
    required this.features,
    required this.categories,
  });

  factory CodingProfile.fromJson(Map<String, dynamic> j) => CodingProfile(
        vehicleSeries: j['vehicle_series'] as String? ?? '',
        make: j['make'] as String? ?? '',
        canAddress: j['can_address'] as String? ?? '',
        canResponse: j['can_response'] as String? ?? '',
        addressing: j['addressing'] as String? ?? '',
        writable: j['writable'] as bool? ?? false,
        featureCount: j['feature_count'] as int? ?? 0,
        features: (j['features'] as List?)
                ?.map((f) => CodingFeature.fromJson(f as Map<String, dynamic>))
                .toList() ??
            [],
        categories: (j['categories'] as Map<String, dynamic>?)?.map(
              (k, v) => MapEntry(k, CodingCategory.fromJson(v as Map<String, dynamic>)),
            ) ??
            {},
      );

  /// Belirtilen kategorideki feature listesi.
  List<CodingFeature> featuresByCategory(String cat) =>
      features.where((f) => f.category == cat).toList();

  /// Kullanılan tüm kategori key'leri (sıralı).
  List<String> get usedCategories {
    final cats = <String>{};
    for (final f in features) {
      cats.add(f.category);
    }
    return cats.toList()..sort();
  }
}

class CodingFeature {
  final String id;
  final String category;
  final String label;
  final String commandRead;
  final int byteIndex;
  final String bitMask;
  final String valueKind;
  final String valueOn;
  final String? valueOff;
  final String? commandWrite;
  final bool writable;
  final String? description;
  final String? writeBlockedReason;

  const CodingFeature({
    required this.id,
    required this.category,
    required this.label,
    required this.commandRead,
    required this.byteIndex,
    required this.bitMask,
    required this.valueKind,
    required this.valueOn,
    this.valueOff,
    this.commandWrite,
    required this.writable,
    this.description,
    this.writeBlockedReason,
  });

  factory CodingFeature.fromJson(Map<String, dynamic> j) => CodingFeature(
        id: j['id'] as String? ?? '',
        category: j['category'] as String? ?? 'misc',
        label: j['label'] as String? ?? '',
        commandRead: j['command_read'] as String? ?? '',
        byteIndex: j['byte_index'] as int? ?? 0,
        bitMask: j['bit_mask'] as String? ?? 'FF',
        valueKind: j['value_kind'] as String? ?? 'hex',
        valueOn: j['value_on'] as String? ?? '',
        valueOff: j['value_off'] as String?,
        commandWrite: j['command_write'] as String?,
        writable: j['writable'] as bool? ?? false,
        description: j['description'] as String?,
        writeBlockedReason: j['write_blocked_reason'] as String?,
      );

  /// OBD'den okunan byte[] dizisinde bu feature açık mı?
  bool isActive(List<int> responseBytes) {
    if (byteIndex >= responseBytes.length) return false;
    final mask = int.tryParse(bitMask, radix: 16) ?? 0xFF;
    final val = responseBytes[byteIndex] & mask;
    final target = int.tryParse(valueOn, radix: 16) ?? 0;
    return val == target;
  }
}

class CodingCategory {
  final String label;
  final String icon;

  const CodingCategory({required this.label, required this.icon});

  factory CodingCategory.fromJson(Map<String, dynamic> j) => CodingCategory(
        label: j['label'] as String? ?? '',
        icon: j['icon'] as String? ?? 'help-circle-outline',
      );
}
