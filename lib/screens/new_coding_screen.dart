import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:otosinyal_obd2/core/app_colors.dart';
import 'package:otosinyal_obd2/l10n/tx.dart';
import 'package:otosinyal_obd2/models/coding_profile.dart';
import 'package:otosinyal_obd2/services/coding_profile_service.dart';
import 'package:otosinyal_obd2/providers/obd_provider.dart';

// ─── ANA KODLAMA EKRANI ───────────────────────────────────────
class NewCodingScreen extends StatefulWidget {
  const NewCodingScreen({super.key});
  @override
  State<NewCodingScreen> createState() => _NewCodingScreenState();
}

class _NewCodingScreenState extends State<NewCodingScreen> {
  List<CodingBrand>? _brands;
  bool _loading = true;
  String _search = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final brands = await CodingProfileService.loadBrands();
    if (mounted) setState(() { _brands = brands; _loading = false; });
  }

  List<CodingBrand> get _filtered {
    if (_brands == null) return [];
    if (_search.isEmpty) return _brands!;
    final q = _search.toLowerCase();
    return _brands!.where((b) =>
        b.name.toLowerCase().contains(q) ||
        b.models.any((m) => m.name.toLowerCase().contains(q))).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            _CodingHeader(
              title: tx('Araç Kodlama'),
              subtitle: _brands != null
                  ? '${_brands!.length} ${tx('marka')} · ${_brands!.fold<int>(0, (s, b) => s + b.totalFeatures)} ${tx('özellik')}'
                  : null,
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
              child: _SearchField(
                hint: tx('Marka veya model ara...'),
                onChanged: (v) => setState(() => _search = v),
              ),
            ),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator(color: AppColors.accent))
                  : _filtered.isEmpty
                      ? Center(child: Text(tx('Sonuç bulunamadı'), style: const TextStyle(color: Colors.white38)))
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(14, 0, 14, 20),
                          itemCount: _filtered.length,
                          itemBuilder: (_, i) => _BrandCard(brand: _filtered[i]),
                        ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── MARKA KARTI ──────────────────────────────────────────────
class _BrandCard extends StatelessWidget {
  const _BrandCard({required this.brand});
  final CodingBrand brand;

  IconData get _icon {
    final n = brand.name.toLowerCase();
    if (n.contains('bmw')) return Icons.directions_car_filled_rounded;
    if (n.contains('mercedes')) return Icons.directions_car_filled_rounded;
    if (n.contains('audi') || n.contains('vag') || n.contains('vw')) return Icons.directions_car_filled_rounded;
    return Icons.directions_car_rounded;
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: AppColors.cardBg,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            HapticFeedback.selectionClick();
            Navigator.of(context).push(MaterialPageRoute(
              builder: (_) => _ModelListScreen(brand: brand),
            ));
          },
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 13, 12, 13),
            child: Row(
              children: [
                Container(
                  width: 44, height: 44,
                  decoration: BoxDecoration(
                    color: AppColors.accent.withValues(alpha: .1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(_icon, color: AppColors.accentBright, size: 24),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(brand.name, style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 3),
                      Text(
                        '${brand.modelCount} ${tx('model')} · ${brand.totalFeatures} ${tx('özellik')}',
                        style: TextStyle(color: Colors.white.withValues(alpha: .45), fontSize: 11, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded, color: Colors.white24, size: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ─── MODEL LİSTESİ ────────────────────────────────────────────
class _ModelListScreen extends StatefulWidget {
  const _ModelListScreen({required this.brand});
  final CodingBrand brand;
  @override
  State<_ModelListScreen> createState() => _ModelListScreenState();
}

class _ModelListScreenState extends State<_ModelListScreen> {
  String _search = '';

  List<CodingModel> get _filtered {
    if (_search.isEmpty) return widget.brand.models;
    final q = _search.toLowerCase();
    return widget.brand.models.where((m) =>
        m.name.toLowerCase().contains(q) ||
        m.ecus.any((e) => e.ecu.toLowerCase().contains(q))).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            _CodingHeader(
              title: widget.brand.name,
              subtitle: '${widget.brand.modelCount} ${tx('model')}',
              showBack: true,
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
              child: _SearchField(
                hint: tx('Model ara...'),
                onChanged: (v) => setState(() => _search = v),
              ),
            ),
            Expanded(
              child: _filtered.isEmpty
                  ? Center(child: Text(tx('Sonuç bulunamadı'), style: const TextStyle(color: Colors.white38)))
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(14, 0, 14, 20),
                      itemCount: _filtered.length,
                      itemBuilder: (_, i) {
                        final model = _filtered[i];
                        return _ModelCard(model: model);
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ModelCard extends StatelessWidget {
  const _ModelCard({required this.model});
  final CodingModel model;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Material(
        color: AppColors.cardBg,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () {
            HapticFeedback.selectionClick();
            Navigator.of(context).push(MaterialPageRoute(
              builder: (_) => _EcuListScreen(model: model),
            ));
          },
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
            child: Row(
              children: [
                Container(
                  width: 36, height: 36,
                  decoration: BoxDecoration(
                    color: AppColors.info.withValues(alpha: .1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.developer_board_rounded, color: AppColors.info, size: 18),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(model.name, style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 2),
                      Text(
                        '${model.ecuCount} ECU · ${model.totalFeatures} ${tx('özellik')}',
                        style: TextStyle(color: Colors.white.withValues(alpha: .4), fontSize: 11, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded, color: Colors.white24, size: 18),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ─── ECU LİSTESİ ──────────────────────────────────────────────
class _EcuListScreen extends StatelessWidget {
  const _EcuListScreen({required this.model});
  final CodingModel model;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            _CodingHeader(
              title: model.name,
              subtitle: '${model.ecuCount} ECU ${tx('modülü')}',
              showBack: true,
            ),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.fromLTRB(14, 4, 14, 20),
                itemCount: model.ecus.length,
                itemBuilder: (_, i) {
                  final ecu = model.ecus[i];
                  return _EcuCard(ecu: ecu);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EcuCard extends StatelessWidget {
  const _EcuCard({required this.ecu});
  final CodingEcuRef ecu;

  @override
  Widget build(BuildContext context) {
    final writableColor = ecu.writable ? AppColors.success : AppColors.warning;
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Material(
        color: AppColors.cardBg,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () {
            HapticFeedback.selectionClick();
            Navigator.of(context).push(MaterialPageRoute(
              builder: (_) => _FeatureScreen(ecu: ecu),
            ));
          },
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
            child: Row(
              children: [
                Container(
                  width: 36, height: 36,
                  decoration: BoxDecoration(
                    color: writableColor.withValues(alpha: .1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    ecu.writable ? Icons.edit_rounded : Icons.visibility_rounded,
                    color: writableColor, size: 18,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(ecu.ecu, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Text(
                            'CAN: ${ecu.canAddress}',
                            style: TextStyle(color: Colors.white.withValues(alpha: .35), fontSize: 10, fontWeight: FontWeight.w600, fontFamily: 'monospace'),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '${ecu.featureCount} ${tx('özellik')}',
                            style: TextStyle(color: Colors.white.withValues(alpha: .35), fontSize: 10, fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                  decoration: BoxDecoration(
                    color: writableColor.withValues(alpha: .12),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    ecu.writable ? tx('YAZILIR') : tx('OKUNUR'),
                    style: TextStyle(color: writableColor, fontSize: 8, fontWeight: FontWeight.w900, letterSpacing: .3),
                  ),
                ),
                const SizedBox(width: 4),
                const Icon(Icons.chevron_right_rounded, color: Colors.white24, size: 18),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ─── FEATURE / ÖZELLİK EKRANI ────────────────────────────────
class _FeatureScreen extends StatefulWidget {
  const _FeatureScreen({required this.ecu});
  final CodingEcuRef ecu;
  @override
  State<_FeatureScreen> createState() => _FeatureScreenState();
}

class _FeatureScreenState extends State<_FeatureScreen> {
  CodingProfile? _profile;
  Map<String, CodingCategory>? _categories;
  bool _loading = true;
  String? _error;
  String _selectedCategory = '';

  // OBD'den okunan live değerler: commandRead → responseBytes
  final Map<String, List<int>> _liveValues = {};
  bool _reading = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final profile = await CodingProfileService.loadProfile(widget.ecu.profileId);
      final cats = await CodingProfileService.loadCategories();
      if (mounted) {
        setState(() {
          _profile = profile;
          _categories = cats;
          _loading = false;
          if (profile.usedCategories.isNotEmpty) {
            _selectedCategory = profile.usedCategories.first;
          }
        });
      }
    } catch (e) {
      if (mounted) setState(() { _error = e.toString(); _loading = false; });
    }
  }

  Future<void> _readAllFeatures() async {
    final obd = context.read<ObdProvider>();
    if (!obd.isRealMode) {
      _snack(tx('OBD bağlantısı gerekli'));
      return;
    }
    setState(() => _reading = true);

    // Grup: her benzersiz commandRead için bir kez OBD'ye sor
    final commands = <String>{};
    for (final f in _profile!.features) {
      if (f.commandRead.isNotEmpty) commands.add(f.commandRead);
    }

    for (final cmd in commands) {
      try {
        final raw = await obd.sendRaw(cmd, timeout: const Duration(seconds: 5));
        if (raw != null && raw.isNotEmpty) {
          // Response'ı parse et — hex string to bytes
          final bytes = _parseHexResponse(raw);
          if (bytes.isNotEmpty) {
            setState(() => _liveValues[cmd] = bytes);
          }
        }
      } catch (_) {}
    }

    setState(() => _reading = false);
    HapticFeedback.mediumImpact();
    _snack(tx('Tüm değerler okundu'));
  }

  List<int> _parseHexResponse(String raw) {
    final clean = raw.replaceAll(RegExp(r'[^0-9A-Fa-f]'), '');
    if (clean.length < 2 || clean.length.isOdd) return [];
    final bytes = <int>[];
    for (var i = 0; i < clean.length; i += 2) {
      bytes.add(int.parse(clean.substring(i, i + 2), radix: 16));
    }
    return bytes;
  }

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: AppColors.cardBg),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Scaffold(
        backgroundColor: AppColors.background,
        body: const Center(child: CircularProgressIndicator(color: AppColors.accent)),
      );
    }
    if (_error != null || _profile == null) {
      return Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: Column(
            children: [
              _CodingHeader(title: widget.ecu.ecu, showBack: true),
              Expanded(child: Center(child: Text(_error ?? tx('Profil yüklenemedi'), style: const TextStyle(color: AppColors.danger)))),
            ],
          ),
        ),
      );
    }

    final profile = _profile!;
    final cats = profile.usedCategories;
    final features = _selectedCategory.isEmpty
        ? profile.features
        : profile.featuresByCategory(_selectedCategory);
    final obd = context.watch<ObdProvider>();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            _CodingHeader(
              title: widget.ecu.ecu,
              subtitle: 'CAN: ${profile.canAddress} → ${profile.canResponse}',
              showBack: true,
              trailing: obd.isRealMode
                  ? IconButton(
                      onPressed: _reading ? null : _readAllFeatures,
                      icon: _reading
                          ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.accentBright))
                          : const Icon(Icons.sync_rounded, color: AppColors.accentBright, size: 22),
                      tooltip: tx('Tümünü oku'),
                    )
                  : null,
            ),

            // Kategori chip'leri
            if (cats.length > 1)
              SizedBox(
                height: 38,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
                  itemCount: cats.length,
                  itemBuilder: (_, i) {
                    final cat = cats[i];
                    final sel = cat == _selectedCategory;
                    final catMeta = _categories?[cat] ?? profile.categories[cat];
                    return Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: GestureDetector(
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setState(() => _selectedCategory = cat);
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          decoration: BoxDecoration(
                            color: sel ? AppColors.accent.withValues(alpha: .2) : AppColors.cardBg,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: sel ? AppColors.accentBright.withValues(alpha: .5) : Colors.white.withValues(alpha: .08),
                            ),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            catMeta?.label ?? cat,
                            style: TextStyle(
                              color: sel ? AppColors.accentBright : Colors.white54,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),

            // Feature listesi
            Expanded(
              child: features.isEmpty
                  ? Center(child: Text(tx('Bu kategoride özellik yok'), style: const TextStyle(color: Colors.white38)))
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(14, 4, 14, 20),
                      itemCount: features.length,
                      itemBuilder: (_, i) {
                        final f = features[i];
                        final live = _liveValues[f.commandRead];
                        return _FeatureCard(
                          feature: f,
                          liveBytes: live,
                          isConnected: obd.isRealMode,
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FeatureCard extends StatelessWidget {
  const _FeatureCard({required this.feature, this.liveBytes, required this.isConnected});
  final CodingFeature feature;
  final List<int>? liveBytes;
  final bool isConnected;

  @override
  Widget build(BuildContext context) {
    final hasLive = liveBytes != null;
    final isActive = hasLive ? feature.isActive(liveBytes!) : null;

    Color statusColor;
    String statusText;
    if (!hasLive) {
      statusColor = Colors.white24;
      statusText = '—';
    } else if (isActive!) {
      statusColor = AppColors.success;
      statusText = tx('AKTİF');
    } else {
      statusColor = Colors.white38;
      statusText = tx('KAPALI');
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            HapticFeedback.selectionClick();
            showModalBottomSheet(
              context: context,
              backgroundColor: Colors.transparent,
              isScrollControlled: true,
              builder: (_) => _FeatureDetailSheet(
                feature: feature,
                liveBytes: liveBytes,
                isConnected: isConnected,
              ),
            );
          },
          borderRadius: BorderRadius.circular(14),
          child: Container(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        decoration: BoxDecoration(
          color: AppColors.cardBg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: hasLive && isActive!
                ? AppColors.success.withValues(alpha: .25)
                : Colors.white.withValues(alpha: .06),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    feature.label,
                    style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w700),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: .12),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    statusText,
                    style: TextStyle(color: statusColor, fontSize: 8, fontWeight: FontWeight.w900, letterSpacing: .3),
                  ),
                ),
              ],
            ),
            if (feature.description != null && feature.description!.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                feature.description!,
                style: TextStyle(color: Colors.white.withValues(alpha: .4), fontSize: 11, height: 1.3),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
            const SizedBox(height: 6),
            Row(
              children: [
                if (feature.writable)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.success.withValues(alpha: .1),
                      borderRadius: BorderRadius.circular(5),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.edit_rounded, color: AppColors.success, size: 10),
                        const SizedBox(width: 3),
                        Text(tx('Kodlanabilir'), style: TextStyle(color: AppColors.success, fontSize: 9, fontWeight: FontWeight.w700)),
                      ],
                    ),
                  )
                else
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: .05),
                      borderRadius: BorderRadius.circular(5),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.lock_rounded, color: Colors.white30, size: 10),
                        const SizedBox(width: 3),
                        Text(tx('Salt Okunur'), style: TextStyle(color: Colors.white30, fontSize: 9, fontWeight: FontWeight.w700)),
                      ],
                    ),
                  ),
                const Spacer(),
                Icon(Icons.chevron_right_rounded, color: Colors.white.withValues(alpha: .2), size: 18),
              ],
            ),
          ],
        ),
      ),
        ),
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  const _InfoChip({required this.label, required this.value});
  final String label, value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: .05),
        borderRadius: BorderRadius.circular(5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label, style: TextStyle(color: Colors.white.withValues(alpha: .3), fontSize: 9, fontWeight: FontWeight.w700)),
          const SizedBox(width: 3),
          Text(value, style: const TextStyle(color: Colors.white54, fontSize: 9, fontWeight: FontWeight.w700, fontFamily: 'monospace')),
        ],
      ),
    );
  }
}

// ─── ÖZELLİK DETAY BOTTOM SHEET ──────────────────────────────
class _FeatureDetailSheet extends StatefulWidget {
  const _FeatureDetailSheet({
    required this.feature,
    this.liveBytes,
    required this.isConnected,
  });
  final CodingFeature feature;
  final List<int>? liveBytes;
  final bool isConnected;

  @override
  State<_FeatureDetailSheet> createState() => _FeatureDetailSheetState();
}

class _FeatureDetailSheetState extends State<_FeatureDetailSheet> {
  bool _showTechnical = false;

  @override
  Widget build(BuildContext context) {
    final feature = widget.feature;
    final liveBytes = widget.liveBytes;
    final isConnected = widget.isConnected;
    final hasLive = liveBytes != null;
    final isActive = hasLive ? feature.isActive(liveBytes!) : null;

    Color statusColor;
    String statusText;
    IconData statusIcon;
    if (!hasLive) {
      statusColor = Colors.white24;
      statusText = tx('Değer okunamadı');
      statusIcon = Icons.help_outline_rounded;
    } else if (isActive!) {
      statusColor = AppColors.success;
      statusText = tx('AKTİF');
      statusIcon = Icons.check_circle_rounded;
    } else {
      statusColor = Colors.white38;
      statusText = tx('KAPALI');
      statusIcon = Icons.cancel_rounded;
    }

    // Mevcut byte değerini göster
    String currentByteHex = '—';
    if (hasLive && feature.byteIndex < liveBytes!.length) {
      currentByteHex = liveBytes![feature.byteIndex].toRadixString(16).toUpperCase().padLeft(2, '0');
    }

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Tutma çizgisi
          Container(
            margin: const EdgeInsets.only(top: 10, bottom: 14),
            width: 36,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: .15),
              borderRadius: BorderRadius.circular(2),
            ),
          ),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Başlık + Durum
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        feature.label,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          height: 1.25,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: statusColor.withValues(alpha: .12),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: statusColor.withValues(alpha: .3)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(statusIcon, color: statusColor, size: 14),
                          const SizedBox(width: 4),
                          Text(
                            statusText,
                            style: TextStyle(color: statusColor, fontSize: 11, fontWeight: FontWeight.w800),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                // Açıklama
                if (feature.description != null && feature.description!.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(
                    feature.description!,
                    style: TextStyle(color: Colors.white.withValues(alpha: .5), fontSize: 13, height: 1.4),
                  ),
                ],

                const SizedBox(height: 16),

                // Teknik bilgiler (açılır/kapanır)
                GestureDetector(
                  onTap: () => setState(() => _showTechnical = !_showTechnical),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: .04),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.white.withValues(alpha: .06)),
                    ),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Icon(Icons.code_rounded, color: Colors.white30, size: 16),
                            const SizedBox(width: 8),
                            Text(tx('Teknik Bilgiler'), style: TextStyle(color: Colors.white38, fontSize: 12, fontWeight: FontWeight.w700)),
                            const Spacer(),
                            Icon(
                              _showTechnical ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded,
                              color: Colors.white30,
                              size: 20,
                            ),
                          ],
                        ),
                        if (_showTechnical) ...[
                          const SizedBox(height: 10),
                          _DetailRow(label: tx('DID Komutu'), value: feature.commandRead),
                          const SizedBox(height: 8),
                          _DetailRow(label: tx('Byte İndeksi'), value: '${feature.byteIndex}'),
                          const SizedBox(height: 8),
                          _DetailRow(label: tx('Bit Maskesi'), value: '0x${feature.bitMask}'),
                          const SizedBox(height: 8),
                          _DetailRow(label: tx('Aktif Değer'), value: '0x${feature.valueOn}'),
                          if (feature.valueOff != null) ...[
                            const SizedBox(height: 8),
                            _DetailRow(label: tx('Pasif Değer'), value: '0x${feature.valueOff}'),
                          ],
                          const SizedBox(height: 8),
                          _DetailRow(label: tx('Mevcut Byte'), value: '0x$currentByteHex'),
                        ],
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                // Durum ve yazma butonu
                if (!isConnected)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.warning.withValues(alpha: .08),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.warning.withValues(alpha: .2)),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.bluetooth_disabled_rounded, color: AppColors.warning, size: 20),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            tx('Kodlama yapmak için OBD adaptörüne bağlanın'),
                            style: TextStyle(color: AppColors.warning, fontSize: 12, fontWeight: FontWeight.w600),
                          ),
                        ),
                      ],
                    ),
                  )
                else if (feature.writable && hasLive)
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        HapticFeedback.mediumImpact();
                        // TODO: kodlama yazma işlemi
                        Navigator.of(context).pop();
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              isActive!
                                  ? tx('Devre dışı bırakma henüz uygulanmadı')
                                  : tx('Aktifleştirme henüz uygulanmadı'),
                            ),
                            backgroundColor: AppColors.cardBg,
                          ),
                        );
                      },
                      icon: Icon(
                        isActive! ? Icons.toggle_off_rounded : Icons.toggle_on_rounded,
                        size: 22,
                      ),
                      label: Text(
                        isActive ? tx('Devre Dışı Bırak') : tx('Aktif Et'),
                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: isActive ? AppColors.danger : AppColors.success,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  )
                else if (!feature.writable)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: .04),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.lock_rounded, color: Colors.white38, size: 18),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            tx('Bu özellik salt okunur — kodlama yapılamaz'),
                            style: TextStyle(color: Colors.white38, fontSize: 12, fontWeight: FontWeight.w600),
                          ),
                        ),
                      ],
                    ),
                  ),

                SizedBox(height: MediaQuery.of(context).padding.bottom + 20),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});
  final String label, value;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: TextStyle(color: Colors.white.withValues(alpha: .4), fontSize: 12)),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 12,
            fontWeight: FontWeight.w700,
            fontFamily: 'monospace',
          ),
        ),
      ],
    );
  }
}

// ─── ORTAK WİDGET'LAR ─────────────────────────────────────────
class _CodingHeader extends StatelessWidget {
  const _CodingHeader({required this.title, this.subtitle, this.showBack = false, this.trailing});
  final String title;
  final String? subtitle;
  final bool showBack;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 8, 6, 6),
      child: Row(
        children: [
          if (showBack)
            IconButton(
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(Icons.arrow_back_ios_rounded, color: Colors.white70, size: 18),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
            ),
          if (!showBack) const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900, letterSpacing: -.3)),
                if (subtitle != null)
                  Text(subtitle!, style: TextStyle(color: Colors.white.withValues(alpha: .4), fontSize: 11, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField({required this.hint, required this.onChanged});
  final String hint;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 40,
      decoration: BoxDecoration(
        color: AppColors.cardBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withValues(alpha: .08)),
      ),
      child: TextField(
        onChanged: onChanged,
        style: const TextStyle(color: Colors.white, fontSize: 13),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: TextStyle(color: Colors.white.withValues(alpha: .25), fontSize: 13),
          prefixIcon: Icon(Icons.search_rounded, color: Colors.white.withValues(alpha: .3), size: 18),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 10),
        ),
      ),
    );
  }
}
