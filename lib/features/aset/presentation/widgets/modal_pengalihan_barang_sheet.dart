import '../../../../shared/widgets/app_quantity_row.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/app_bottom_sheet_wrapper.dart';
import '../../../../shared/widgets/app_toast.dart';
import '../../../../shared/widgets/custom_button.dart';
import '../../../../shared/widgets/app_quantity_stepper.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../master/presentation/providers/master_barang_provider.dart';
import '../providers/pengalihan_provider.dart';
import 'pengalihan_picker_field.dart';

/// Bottom sheet form pengajuan pengalihan barang antar gudang.
class ModalPengalihanBarangSheet extends ConsumerStatefulWidget {
  /// Membuat sheet pengalihan barang (tanpa parameter; user dan gudang tujuan diambil dari sesi login).
  const ModalPengalihanBarangSheet({super.key});

  /// Menampilkan sheet pengalihan barang sebagai modal bottom sheet; mengembalikan true bila pengajuan berhasil.
  static Future<bool?> show(BuildContext context) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => const ModalPengalihanBarangSheet(),
    );
  }

  /// Membuat state untuk sheet pengalihan barang.
  @override
  ConsumerState<ModalPengalihanBarangSheet> createState() => _ModalPengalihanBarangSheetState();
}

/// State sheet pengalihan barang: menyimpan input form, barang, gudang asal, dan jumlah, serta mengurus proses submit.
class _ModalPengalihanBarangSheetState extends ConsumerState<ModalPengalihanBarangSheet> {
  final _formKey = GlobalKey<FormState>();
  final _alasanController = TextEditingController();
  final _catatanController = TextEditingController();
  int _quantity = 1;

  int? _selectedBarangId;
  int? _selectedGudangAsalId;

  /// Melepas controller teks saat sheet ditutup agar tidak bocor memori.
  @override
  void dispose() {
    _alasanController.dispose();
    _catatanController.dispose();
    super.dispose();
  }

  /// Memvalidasi form dan stok gudang asal, lalu mengajukan pengalihan barang ke server dan menampilkan hasilnya.
  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final user = ref.read(authStateProvider).user;
    final gudangTujuanId = user?.gudang?.id;

    if (_selectedGudangAsalId == null) {
      AppToast.error(context, 'Pilih fasilitas gudang asal penyedia barang.');
      return;
    }

    if (gudangTujuanId != null && _selectedGudangAsalId == gudangTujuanId) {
      AppToast.error(context, 'Gudang asal dan gudang tujuan pengalihan tidak boleh sama.');
      return;
    }

    final jumlah = _quantity;
    if (_selectedBarangId != null && _selectedGudangAsalId != null) {
      final stokAsync = ref.read(stokTersediaGudangProvider((barangId: _selectedBarangId!, gudangId: _selectedGudangAsalId!)));
      final stokTersedia = stokAsync.valueOrNull;
      if (stokTersedia != null && (stokTersedia <= 0 || jumlah > stokTersedia)) {
        AppToast.error(context, 'Jumlah kuantitas melebihi stok tersedia di gudang asal (maksimal $stokTersedia).');
        return;
      }
    }

    final payload = {
      'barang_id': _selectedBarangId,
      'gudang_asal_id': _selectedGudangAsalId,
      'gudang_tujuan_id': gudangTujuanId,
      'jumlah': jumlah,
      'tanggal_pengalihan': DateTime.now().toIso8601String().substring(0, 10),
      'alasan': _alasanController.text.trim(),
      if (_catatanController.text.trim().isNotEmpty) 'catatan': _catatanController.text.trim(),
    };

    final notifier = ref.read(pengalihanActionProvider.notifier);
    final ok = await notifier.ajukanPengalihanBarang(payload);

    if (!mounted) return;
    final state = ref.read(pengalihanActionProvider);

    if (ok) {
      AppToast.success(context, state.successMessage ?? 'Pengalihan barang berhasil diajukan.');
      Navigator.pop(context, true);
    } else {
      AppToast.error(context, state.errorMessage ?? 'Gagal mengajukan pengalihan barang.');
    }
  }

  /// Membangun bottom sheet form pengajuan pengalihan barang gudang: pilih barang, gudang asal, jumlah, alasan, dan tombol kirim.
  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authStateProvider).user;
    final gudangTujuanNama = user?.gudang?.nama ?? 'Fasilitas Gudang Pengguna';
    final barangAsync = ref.watch(masterBarangListProvider);
    final gudangsAsync = ref.watch(masterGudangListProvider);
    final actionState = ref.watch(pengalihanActionProvider);

    final stokTersediaAsync = (_selectedBarangId != null && _selectedGudangAsalId != null)
        ? ref.watch(stokTersediaGudangProvider((barangId: _selectedBarangId!, gudangId: _selectedGudangAsalId!)))
        : null;
    final stokTersedia = stokTersediaAsync?.valueOrNull;

    return AppBottomSheetWrapper(
      maxHeightFactor: 0.9,
      child: Flexible(
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Header
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: const BoxDecoration(
                        color: AppColors.tintBlueBg,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(LucideIcons.boxes, color: AppColors.tintBlue, size: 22),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Pengalihan Barang Gudang',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Transfer persediaan logistik & BHP antar fasilitas gudang',
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),

                // ================= Tahap 1: Komoditas & Fasilitas Asal =================
                Container(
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
                        'Tahap 1: Komoditas & Fasilitas Asal',
                        style: Theme.of(context).textTheme.labelMedium,
                      ),
                      const SizedBox(height: 10),

                      // Locked Gudang Tujuan
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(LucideIcons.lock, size: 13, color: AppColors.textSecondary),
                              const SizedBox(width: 5),
                              Expanded(
                                child: Text(
                                  'Gudang Tujuan (Terkunci):',
                                  style: Theme.of(context).textTheme.labelMedium?.copyWith(color: AppColors.textSecondary),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            gudangTujuanNama,
                            style: Theme.of(context).textTheme.titleSmall,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // Pemilih Komoditas Barang (dengan pencarian)
                      barangAsync.when(
                        data: (items) {
                          final consumableItems = items.where((b) => b.tipe != 'ASET').toList();
                          final barangOptions = consumableItems.map((b) {
                            return PengalihanPickerOption<int>(
                              value: b.id,
                              title: b.nama,
                              subtitle: '${b.kode} • ${b.kategori} (${b.satuan})',
                              searchText: '${b.nama} ${b.kode} ${b.kategori} ${b.merek} ${b.satuan}',
                            );
                          }).toList();

                          return PengalihanPickerField<int>(
                            fieldKey: const Key('dropdown_barang_logistik'),
                            label: 'Pilih Komoditas Barang (BHP/Logistik) *',
                            sheetTitle: 'Pilih Komoditas Barang',
                            placeholder: 'Pilih komoditas barang logistik...',
                            icon: LucideIcons.package,
                            accentColor: AppColors.tintBlue,
                            value: _selectedBarangId,
                            options: barangOptions,
                            searchable: true,
                            searchHint: 'Cari nama, kode, atau kategori barang...',
                            emptySearchText: 'Tidak ada komoditas barang yang sesuai.',
                            requiredMessage: 'Pilih komoditas barang',
                            onChanged: (val) {
                              setState(() {
                                _selectedBarangId = val;
                                if (_selectedGudangAsalId != null) {
                                  final stock = ref.read(stokTersediaGudangProvider(
                                    (barangId: _selectedBarangId!, gudangId: _selectedGudangAsalId!),
                                  )).valueOrNull ?? 0;
                                  if (stock <= 0) {
                                    _selectedGudangAsalId = null;
                                  }
                                }
                              });
                            },
                          );
                        },
                        loading: () => const LinearProgressIndicator(),
                        error: (_, __) => const Text('Gagal memuat daftar barang'),
                      ),
                      const SizedBox(height: 12),

                      // Pemilih Gudang Asal Penyedia (Eksklusi Gudang Sendiri & Hanya Gudang Berstok)
                      if (_selectedBarangId == null)
                        const PengalihanPickerField<int>(
                          fieldKey: Key('dropdown_gudang_asal_barang'),
                          label: 'Gudang Asal Penyedia (Sumber) *',
                          sheetTitle: 'Pilih Gudang Asal Penyedia',
                          placeholder: 'Pilih komoditas barang terlebih dahulu',
                          icon: LucideIcons.warehouse,
                          accentColor: AppColors.tintBlue,
                          value: null,
                          options: [],
                          enabled: false,
                          requiredMessage: 'Pilih gudang asal penyedia',
                        )
                      else
                        gudangsAsync.when(
                          data: (gudangs) {
                            final userGudangId = user?.gudang?.id;
                            final availableGudangs =
                                gudangs.where((g) => g.id != userGudangId).toList();

                            final stockMap = <int, int>{};
                            for (final g in availableGudangs) {
                              final stockState = ref.watch(stokTersediaGudangProvider(
                                  (barangId: _selectedBarangId!, gudangId: g.id)));
                              stockMap[g.id] = stockState.valueOrNull ?? 0;
                            }

                            final eligibleGudangs = availableGudangs
                                .where((g) => (stockMap[g.id] ?? 0) > 0)
                                .toList();

                            if (_selectedGudangAsalId != null &&
                                !eligibleGudangs.any((g) => g.id == _selectedGudangAsalId)) {
                              _selectedGudangAsalId = null;
                            }

                            if (eligibleGudangs.isEmpty) {
                              return const PengalihanPickerField<int>(
                                fieldKey: Key('dropdown_gudang_asal_barang'),
                                label: 'Gudang Asal Penyedia (Sumber) *',
                                sheetTitle: 'Pilih Gudang Asal Penyedia',
                                placeholder: 'Tidak ada gudang dengan stok tersedia',
                                icon: LucideIcons.warehouse,
                                accentColor: AppColors.tintBlue,
                                value: null,
                                options: [],
                                enabled: false,
                                requiredMessage: 'Pilih gudang asal penyedia',
                              );
                            }

                            final gudangOptions = eligibleGudangs.map((g) {
                              final stock = stockMap[g.id] ?? 0;
                              return PengalihanPickerOption<int>(
                                value: g.id,
                                title: g.nama,
                                subtitle: 'Kode: ${g.kode}',
                                badge: '$stock unit',
                                searchText: '${g.nama} ${g.kode}',
                              );
                            }).toList();

                            final selectedBarang = barangAsync.valueOrNull
                                ?.where((b) => b.id == _selectedBarangId)
                                .firstOrNull;
                            final selectedGudang = eligibleGudangs
                                .where((g) => g.id == _selectedGudangAsalId)
                                .firstOrNull;

                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                PengalihanPickerField<int>(
                                  fieldKey: const Key('dropdown_gudang_asal_barang'),
                                  label: 'Gudang Asal Penyedia (Sumber) *',
                                  sheetTitle: 'Pilih Gudang Asal Penyedia',
                                  placeholder: 'Pilih gudang asal penyedia...',
                                  icon: LucideIcons.warehouse,
                                  accentColor: AppColors.tintBlue,
                                  value: _selectedGudangAsalId,
                                  options: gudangOptions,
                                  searchHint: 'Cari nama atau kode gudang...',
                                  emptySearchText: 'Tidak ada gudang yang sesuai.',
                                  requiredMessage: 'Pilih gudang asal penyedia',
                                  onChanged: (val) =>
                                      setState(() => _selectedGudangAsalId = val),
                                ),
                                if (selectedBarang != null && selectedGudang != null) ...[
                                  const SizedBox(height: 12),
                                  Container(
                                    width: double.infinity,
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
                                                selectedBarang.nama,
                                                style: Theme.of(context).textTheme.titleSmall,
                                                maxLines: 2,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                              decoration: BoxDecoration(
                                                color: AppColors.tintBlueBg,
                                                borderRadius: BorderRadius.circular(6),
                                              ),
                                              child: Text(
                                                selectedBarang.tipeLabel,
                                                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                                      color: AppColors.tintBlue,
                                                      fontWeight: FontWeight.w700,
                                                    ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 6),
                                        Text(
                                          'Kode: ${selectedBarang.kode} • Satuan: ${selectedBarang.satuan}',
                                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                                color: AppColors.textSecondary,
                                                fontFamily: 'JetBrains Mono',
                                              ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          'Gudang Asal (Sumber): ${selectedGudang.nama} • ${stockMap[selectedGudang.id] ?? 0} unit',
                                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                                color: AppColors.textPrimary,
                                                fontWeight: FontWeight.w600,
                                              ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ],
                            );
                          },
                          loading: () => const LinearProgressIndicator(),
                          error: (_, __) =>
                              const Text('Gagal memuat gudang asal'),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // ================= Tahap 2: Kuantitas & Alasan =================
                Container(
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
                        'Tahap 2: Kuantitas & Alasan',
                        style: Theme.of(context).textTheme.labelMedium,
                      ),
                      const SizedBox(height: 12),

                      if (_selectedBarangId != null && _selectedGudangAsalId != null && stokTersediaAsync != null) ...[
                        stokTersediaAsync.when(
                          data: (stok) {
                            final isHabis = stok <= 0;
                            return Container(
                              margin: const EdgeInsets.only(bottom: 12),
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                              decoration: BoxDecoration(
                                color: isHabis ? AppColors.danger.withValues(alpha: 0.08) : AppColors.tintTealBg,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: isHabis ? AppColors.danger.withValues(alpha: 0.3) : AppColors.tintTeal.withValues(alpha: 0.3),
                                ),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    isHabis ? LucideIcons.alertTriangle : LucideIcons.packageCheck,
                                    size: 16,
                                    color: isHabis ? AppColors.danger : AppColors.tintTeal,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      isHabis
                                          ? 'Stok kosong di gudang asal terpilih (0 unit).'
                                          : 'Stok tersedia di gudang asal: $stok unit',
                                      style: Theme.of(context).textTheme.labelMedium?.copyWith(color: isHabis ? AppColors.danger : AppColors.tintTeal),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                          loading: () => const LinearProgressIndicator(),
                          error: (_, __) => const SizedBox.shrink(),
                        ),
                      ],

                      // Stepper Kuantitas
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: AppQuantityRow(
                          information: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Jumlah Kuantitas Dialihkan *',
                                    style: Theme.of(context).textTheme.labelMedium,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    stokTersedia != null && stokTersedia > 0
                                        ? 'Maksimal $stokTersedia unit tersedia'
                                        : 'Pilih barang & gudang asal terlebih dahulu',
                                    style: Theme.of(context).textTheme.bodySmall?.copyWith(color: stokTersedia != null && stokTersedia > 0
                                          ? AppColors.textSecondary
                                          : AppColors.warning),
                                  ),
                                ],
                              ),
                          control: AppQuantityStepper(
                              key: const Key('stepper_jumlah_barang'),
                              value: _quantity,
                              min: 1,
                              max: (stokTersedia != null && stokTersedia > 0) ? stokTersedia : null,
                              onChanged: (val) {
                                setState(() {
                                  _quantity = val;
                                });
                              },
                              onMaxReached: () {
                                if (stokTersedia != null) {
                                  AppToast.info(context, 'Mencapai batas stok maksimum ($stokTersedia unit).');
                                }
                              },
                            ),
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Alasan
                      TextFormField(
                        key: const Key('field_alasan_barang'),
                        controller: _alasanController,
                        maxLines: 2,
                        decoration: const InputDecoration(
                          labelText: 'Alasan / Dasar Pengalihan (Wajib) *',
                          hintText: 'Jelaskan kebutuhan pengalihan persediaan logistik ini...',
                          prefixIcon: Icon(LucideIcons.fileText, size: 18),
                        ),
                        validator: (v) {
                          if (v == null || v.trim().length < 5) {
                            return 'Alasan pengalihan wajib diisi minimal 5 karakter';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 10),

                      // Catatan Opsional
                      TextFormField(
                        controller: _catatanController,
                        decoration: const InputDecoration(
                          labelText: 'Catatan Tambahan (Opsional)',
                          hintText: 'Nomor batch, kondisi kemasan, instruksi pengiriman...',
                          prefixIcon: Icon(LucideIcons.messageSquare, size: 18),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // Submit Button
                CustomButton(
                  text: 'Ajukan Pengalihan Barang',
                  isLoading: actionState.isLoading,
                  onPressed: _submit,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
