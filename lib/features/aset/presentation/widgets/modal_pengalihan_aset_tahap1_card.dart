import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../data/models/aset_tersedia_model.dart';
import 'pengalihan_picker_field.dart';

/// Tahap 1 form pengalihan aset: lokasi tujuan terkunci dan pilihan 2-step aset sumber (komoditas & fasilitas).
class ModalPengalihanAsetTahap1Card extends StatelessWidget {
  final String lokasiTujuanUser;
  final bool isAsetPreselected;
  final String? selectedKomoditas;
  final AsetTersediaModel? chosenAset;
  final AsyncValue<List<AsetTersediaModel>> katalogAsync;
  final ValueChanged<String?> onKomoditasChanged;
  final void Function(AsetTersediaModel aset, int count) onFacilityChanged;

  /// Membuat kartu tahap 1 dengan data lokasi tujuan, komoditas, fasilitas, dan aset terpilih.
  const ModalPengalihanAsetTahap1Card({
    super.key,
    required this.lokasiTujuanUser,
    required this.isAsetPreselected,
    required this.selectedKomoditas,
    required this.chosenAset,
    required this.katalogAsync,
    required this.onKomoditasChanged,
    required this.onFacilityChanged,
  });

  /// Membangun kartu tahap 1: lokasi tujuan terkunci dan pemilih 2-step komoditas serta fasilitas asal.
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.canvas,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Tahap 1: Komoditas & Fasilitas Asal (Sumber)',
            style: Theme.of(context).textTheme.labelMedium,
          ),
          const SizedBox(height: 10),

          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(LucideIcons.lock, size: 13, color: AppColors.textSecondary),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(
                      'Lokasi Tujuan (Terkunci):',
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(color: AppColors.textSecondary),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 3),
              Text(
                lokasiTujuanUser,
                style: Theme.of(context).textTheme.titleSmall,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Pilihan Aset Sumber
          if (isAsetPreselected && chosenAset != null) ...[
            _ChosenAsetInfo(
              aset: chosenAset!,
              spacing: 4,
              asalLabel: 'Fasilitas Asal (Sumber): ${chosenAset!.namaPenyedia}',
            ),
          ] else ...[
            katalogAsync.when(
              data: (asets) {
                if (asets.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Text(
                      'Tidak ada aset fisik tersedia dari fasilitas lain yang siap dialihkan.',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.warning),
                    ),
                  );
                }

                final uniqueKomoditas =
                    asets.map((a) => a.namaKomoditas).toSet().toList();

                final komoditasOptions = uniqueKomoditas.map((k) {
                  final itemsForKomoditas = asets
                      .where((a) =>
                          a.namaKomoditas.trim().toLowerCase() ==
                          k.trim().toLowerCase())
                      .toList();
                  final facilityCount = itemsForKomoditas
                      .map((a) => '${a.tipePenyedia}_${a.penyediaId ?? a.namaPenyedia}')
                      .toSet()
                      .length;
                  final kategori = itemsForKomoditas.first.kategori;
                  final searchTokens = <String>{
                    k,
                    kategori,
                    ...itemsForKomoditas.map((a) => a.kodeAset),
                    ...itemsForKomoditas.map((a) => a.namaPenyedia),
                  }.join(' ');
                  return PengalihanPickerOption<String>(
                    value: k,
                    title: k,
                    subtitle: '$kategori • $facilityCount fasilitas penyedia',
                    badge: '${itemsForKomoditas.length} unit',
                    searchText: searchTokens,
                  );
                }).toList();

                final matchingAssets = selectedKomoditas != null
                    ? asets
                        .where((a) =>
                            a.namaKomoditas.trim().toLowerCase() ==
                            selectedKomoditas!.trim().toLowerCase())
                        .toList()
                    : <AsetTersediaModel>[];

                final Map<String, List<AsetTersediaModel>> facilityMap = {};
                for (final a in matchingAssets) {
                  final key =
                      '${a.tipePenyedia}_${a.penyediaId ?? a.namaPenyedia}';
                  facilityMap.putIfAbsent(key, () => []).add(a);
                }

                final facilityOptions = facilityMap.entries.map((entry) {
                  final facilityAssets = entry.value;
                  final firstAset = facilityAssets.first;
                  final count = facilityAssets.length;
                  return PengalihanPickerOption<String>(
                    value: entry.key,
                    title: firstAset.namaPenyedia,
                    subtitle: '${firstAset.tipePenyedia} • Kondisi ${firstAset.kondisi}',
                    badge: '$count unit',
                    searchText:
                        '${firstAset.namaPenyedia} ${firstAset.tipePenyedia} ${firstAset.lokasiLengkap}',
                  );
                }).toList();

                final currentFacilityKey = chosenAset != null
                    ? '${chosenAset!.tipePenyedia}_${chosenAset!.penyediaId ?? chosenAset!.namaPenyedia}'
                    : null;
                final validFacilityKey =
                    facilityMap.containsKey(currentFacilityKey)
                        ? currentFacilityKey
                        : null;

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Step 1: select asset commodity (searchable bottom sheet)
                    PengalihanPickerField<String>(
                      fieldKey: const Key('dropdown_komoditas_aset'),
                      label: 'Pilih Komoditas Aset *',
                      sheetTitle: 'Pilih Komoditas Aset',
                      placeholder: 'Pilih komoditas aset fisik...',
                      icon: LucideIcons.armchair,
                      accentColor: AppColors.primaryPurple,
                      value: selectedKomoditas,
                      options: komoditasOptions,
                      searchable: true,
                      searchHint: 'Cari nama, kategori, atau kode aset...',
                      emptySearchText: 'Tidak ada komoditas aset yang sesuai.',
                      requiredMessage: 'Pilih komoditas aset',
                      onChanged: (val) => onKomoditasChanged(val),
                    ),
                    const SizedBox(height: 12),

                    // Step 2: select origin provider facility
                    PengalihanPickerField<String>(
                      fieldKey: const Key('dropdown_penyedia_asal_aset'),
                      label: 'Fasilitas Asal Penyedia (Sumber) *',
                      sheetTitle: 'Pilih Fasilitas Asal Penyedia',
                      placeholder: selectedKomoditas == null
                          ? 'Pilih komoditas aset terlebih dahulu'
                          : 'Pilih fasilitas asal penyedia...',
                      icon: LucideIcons.building,
                      accentColor: AppColors.primaryPurple,
                      value: validFacilityKey,
                      options: selectedKomoditas == null
                          ? const []
                          : facilityOptions,
                      enabled: selectedKomoditas != null &&
                          facilityOptions.isNotEmpty,
                      searchHint: 'Cari nama unit atau gudang asal...',
                      emptySearchText:
                          'Tidak ada fasilitas penyedia yang sesuai.',
                      requiredMessage: 'Pilih fasilitas asal',
                      onChanged: (key) {
                        if (facilityMap.containsKey(key)) {
                          final items = facilityMap[key]!;
                          onFacilityChanged(items.first, items.length);
                        }
                      },
                    ),

                    if (chosenAset != null) ...[
                      const SizedBox(height: 12),
                      _ChosenAsetInfo(
                        aset: chosenAset!,
                        spacing: 4,
                        asalLabel:
                            'Fasilitas Asal (Sumber): ${chosenAset!.namaPenyedia} • Kondisi: ${chosenAset!.kondisi}',
                      ),
                    ],
                  ],
                );
              },
              loading: () => const LinearProgressIndicator(),
              error: (_, __) =>
                  const Text('Gagal memuat katalog aset tersedia'),
            ),
          ],
        ],
      ),
    );
  }
}

/// Panel ringkasan informasi aset fisik yang dipilih pada tahap 1.
class _ChosenAsetInfo extends StatelessWidget {
  final AsetTersediaModel aset;
  final double spacing;
  final String asalLabel;

  /// Membuat panel info aset terpilih dengan jarak dan label asal.
  const _ChosenAsetInfo({
    required this.aset,
    required this.spacing,
    required this.asalLabel,
  });

  /// Membangun ringkasan aset terpilih (nama, kode, lokasi asal) agar user bisa memverifikasi sebelum mengajukan.
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  aset.namaKomoditas,
                  style: Theme.of(context).textTheme.titleSmall,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.tintVioletBg,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  aset.tipePenyedia,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: AppColors.primaryPurple,
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ),
            ],
          ),
          SizedBox(height: spacing + 2),
          Text(
            'Kode: ${aset.kodeAset} • SN: ${aset.nomorSeri}',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.textSecondary,
                  fontFamily: 'JetBrains Mono',
                ),
          ),
          SizedBox(height: spacing),
          Text(
            asalLabel,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
          ),
        ],
      ),
    );
  }
}
