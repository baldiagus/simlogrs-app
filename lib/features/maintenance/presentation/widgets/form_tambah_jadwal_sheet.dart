import 'package:flutter/material.dart';
import '../../../../core/network/user_error_message.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/app_formatters.dart';
import '../../../../shared/widgets/app_bottom_sheet_wrapper.dart';
import '../../../../shared/widgets/app_toast.dart';
import '../../../../shared/widgets/custom_button.dart';
import '../../../../shared/widgets/app_search_bar.dart';
import '../../../dashboard/presentation/providers/dashboard_provider.dart';
import '../../data/repositories/ipsrs_repository.dart';
import '../providers/ipsrs_providers.dart';
import '../providers/tiket_maintenance_provider.dart';

class FormTambahJadwalSheet extends ConsumerStatefulWidget {
  /// Membuat FormTambahJadwalSheet.
  const FormTambahJadwalSheet({super.key});

  /// Tampilkan sheet sebagai bottom sheet; hasilnya true jika data tersimpan.
  static Future<bool?> show(BuildContext context) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const FormTambahJadwalSheet(),
    );
  }

  /// Membuat state mutable untuk widget ini.
  @override
  ConsumerState<FormTambahJadwalSheet> createState() => _FormTambahJadwalSheetState();
}

class _FormTambahJadwalSheetState extends ConsumerState<FormTambahJadwalSheet> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _jenisCtrl = TextEditingController(text: 'Servis Pemeliharaan Berkala');
  final TextEditingController _intervalNilaiCtrl = TextEditingController(text: '1');
  final TextEditingController _catatanCtrl = TextEditingController();

  int? _selectedAsetId;
  int? _selectedTeknisiId;
  String _intervalTipe = 'BULAN';
  DateTime _tanggalBerikutnya = DateTime.now().add(const Duration(days: 30));
  bool _isLoading = false;

  /// Bersihkan controller dan resource saat widget dilepas.
  @override
  void dispose() {
    _jenisCtrl.dispose();
    _intervalNilaiCtrl.dispose();
    _catatanCtrl.dispose();
    super.dispose();
  }

  /// Tampilkan date picker dan simpan tanggal terpilih ke form.
  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _tanggalBerikutnya,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365 * 5)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColors.primaryPurple,
              onPrimary: Colors.white,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() => _tanggalBerikutnya = picked);
    }
  }

  /// Validasi form lalu kirim data ke server dan tampilkan hasilnya.
  Future<void> _submit() async {
    if (_selectedAsetId == null) {
      AppToast.error(context, 'Pilih sarana / aset yang akan dijadwalkan servis.');
      return;
    }

    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    if (_selectedTeknisiId == null) {
      AppToast.error(context, 'Pilih penanggung jawab teknisi terlebih dahulu.');
      return;
    }

    final intervalNilai = int.tryParse(_intervalNilaiCtrl.text.trim()) ?? 1;
    if (intervalNilai <= 0) {
      AppToast.error(context, 'Interval waktu pemeliharaan minimal 1.');
      return;
    }

    setState(() => _isLoading = true);
    try {
      final repo = ref.read(ipsrsRepositoryProvider);
      final fmtTanggal =
          '${_tanggalBerikutnya.year.toString().padLeft(4, '0')}-${_tanggalBerikutnya.month.toString().padLeft(2, '0')}-${_tanggalBerikutnya.day.toString().padLeft(2, '0')}';

      final res = await repo.simpanJadwalPreventif(
        asetId: _selectedAsetId!,
        jenisMaintenance: _jenisCtrl.text.trim(),
        intervalNilai: intervalNilai,
        intervalTipe: _intervalTipe,
        tanggalBerikutnya: fmtTanggal,
        teknisiId: _selectedTeknisiId!,
        catatan: _catatanCtrl.text.trim(),
      );

      if (mounted) {
        final kode = res['kode']?.toString() ?? 'Jadwal';
        AppToast.success(context, 'Jadwal preventif $kode berhasil ditambahkan.');
        ref.invalidate(jadwalPreventifListProvider);
        ref.invalidate(dashboardSummaryProvider);
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        AppToast.error(context, userErrorMessage(e, action: 'menyimpan jadwal preventif'));
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  /// Membangun tampilan _FormTambahJadwalSheetState.
  @override
  Widget build(BuildContext context) {
    final katalogAsetAsync = ref.watch(rekamMedisKatalogProvider);
    final teknisiListAsync = ref.watch(teknisiListProvider);

    return AppBottomSheetWrapper(
      maxHeightFactor: 0.88,
      title: 'Tambah Jadwal Preventif',
      subtitle: 'Khusus Kepala / Koordinator Teknisi IPSRS',
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Pilih Sarana / Aset
              Text(
                'Pilih Sarana / Aset Fisik *',
                style: Theme.of(context).textTheme.labelSmall!.copyWith(fontWeight: FontWeight.w700,  color: AppColors.textPrimary),
              ),
              const SizedBox(height: 6),
              katalogAsetAsync.when(
                data: (items) {
                  final selected = items.where((a) => a.id == _selectedAsetId).firstOrNull;
                  return FormField<int>(
                    initialValue: _selectedAsetId,
                    validator: (_) => _selectedAsetId == null ? 'Sarana / aset wajib dipilih' : null,
                    builder: (field) => InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () async {
                        var query = '';
                        final id = await showModalBottomSheet<int>(
                          context: context,
                          isScrollControlled: true,
                          useSafeArea: true,
                          builder: (sheetContext) => StatefulBuilder(
                            builder: (context, update) {
                              final filtered = items.where((a) =>
                                '${a.kodeAset} ${a.namaSarana} ${a.lokasi}'.toLowerCase().contains(query)).toList();
                              return Padding(
                                padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
                                child: SizedBox(
                                  height: MediaQuery.sizeOf(context).height * 0.72,
                                  child: Column(children: [
                                    Padding(
                                      padding: const EdgeInsets.fromLTRB(20, 12, 8, 8),
                                      child: Row(children: [
                                        Expanded(child: Text('Pilih Sarana / Aset Fisik', style: Theme.of(context).textTheme.titleMedium)),
                                        IconButton(tooltip: 'Tutup', onPressed: () => Navigator.pop(sheetContext), icon: const Icon(Icons.close)),
                                      ]),
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.symmetric(horizontal: 20),
                                      child: AppSearchBar(
                                        hint: 'Cari kode, nama, atau lokasi aset...',
                                        onChanged: (value) => update(() => query = value.trim().toLowerCase()),
                                        onClear: () => update(() => query = ''),
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    Expanded(child: filtered.isEmpty
                                      ? const Center(child: Text('Tidak ada aset yang sesuai.'))
                                      : ListView.separated(
                                          padding: const EdgeInsets.symmetric(horizontal: 12),
                                          itemCount: filtered.length,
                                          separatorBuilder: (_, __) => const Divider(height: 1),
                                          itemBuilder: (context, index) {
                                            final aset = filtered[index];
                                            return ListTile(
                                              title: Text(aset.namaSarana, style: Theme.of(context).textTheme.titleSmall),
                                              subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                                Text(aset.kodeAset, style: Theme.of(context).textTheme.labelSmall),
                                                Text(aset.lokasi),
                                              ]),
                                              selected: aset.id == _selectedAsetId,
                                              trailing: aset.id == _selectedAsetId ? const Icon(Icons.check_circle, color: AppColors.primaryPurple) : null,
                                              onTap: () => Navigator.pop(sheetContext, aset.id),
                                            );
                                          },
                                        )),
                                  ]),
                                ),
                              );
                            },
                          ),
                        );
                        if (!mounted || id == null) return;
                        setState(() => _selectedAsetId = id);
                        field.didChange(id);
                      },
                      child: InputDecorator(
                        decoration: InputDecoration(errorText: field.errorText, suffixIcon: const Icon(Icons.expand_more)),
                        child: selected == null
                          ? const Text('Pilih aset rumah sakit...')
                          : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(selected.namaSarana, style: Theme.of(context).textTheme.titleSmall),
                              Text(selected.kodeAset, style: Theme.of(context).textTheme.labelSmall),
                              Text(selected.lokasi, style: Theme.of(context).textTheme.bodySmall),
                            ]),
                      ),
                    ),
                  );
                },
                loading: () => const LinearProgressIndicator(),
                error: (err, _) => Text(
                  userErrorMessage(err, action: 'memuat katalog aset'),
                  style: Theme.of(context).textTheme.bodySmall!.copyWith(color: AppColors.danger),
                ),
              ),
              const SizedBox(height: 14),

              // 2. Jenis Pekerjaan Maintenance
              Text(
                'Jenis Pekerjaan Pemeliharaan *',
                style: Theme.of(context).textTheme.labelSmall!.copyWith(fontWeight: FontWeight.w700,  color: AppColors.textPrimary),
              ),
              const SizedBox(height: 6),
              TextFormField(
                controller: _jenisCtrl,
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  hintText: 'Misal: Servis AC Rutin, Kalibrasi Sensor O2...',
                ),
                validator: (val) => (val == null || val.trim().length < 3) ? 'Jenis pekerjaan minimal 3 karakter' : null,
              ),
              const SizedBox(height: 14),

              // 3. Frekuensi & Interval Waktu
              Text(
                'Frekuensi Servis Berkala *',
                style: Theme.of(context).textTheme.labelSmall!.copyWith(fontWeight: FontWeight.w700,  color: AppColors.textPrimary),
              ),
              const SizedBox(height: 6),
              LayoutBuilder(builder: (context, constraints) {
                final width = constraints.maxWidth < 260 * MediaQuery.textScalerOf(context).scale(1)
                    ? constraints.maxWidth : (constraints.maxWidth - 8) / 2;
                return Wrap(
                spacing: 8,
                runSpacing: 10,
                children: [
                  SizedBox(
                    width: constraints.maxWidth,
                    child: Text('Setiap', style: Theme.of(context).textTheme.bodyMedium!.copyWith(color: AppColors.textSecondary)),
                  ),
                  SizedBox(
                    width: width,
                    child: TextFormField(
                      controller: _intervalNilaiCtrl,
                      keyboardType: TextInputType.number,
                      textAlign: TextAlign.center,
                      decoration: const InputDecoration(
                        border: OutlineInputBorder(),
                        contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                      ),
                      validator: (val) => (val == null || val.isEmpty) ? 'Wajib' : null,
                    ),
                  ),
                  SizedBox(
                    width: width,
                    child: DropdownButtonFormField<String>(
                      isExpanded: true,
                      itemHeight: null,
                      initialValue: _intervalTipe,
                      decoration: const InputDecoration(
                        border: OutlineInputBorder(),
                        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      ),
                      items: const [
                        DropdownMenuItem(value: 'HARI', child: Text('Hari')),
                        DropdownMenuItem(value: 'MINGGU', child: Text('Minggu')),
                        DropdownMenuItem(value: 'BULAN', child: Text('Bulan')),
                        DropdownMenuItem(value: 'TAHUN', child: Text('Tahun')),
                      ],
                      onChanged: (val) {
                        if (val != null) setState(() => _intervalTipe = val);
                      },
                    ),
                  ),
                ],
                );
              }),
              const SizedBox(height: 14),

              // 4. Tanggal Servis Berikutnya
              Text(
                'Tanggal Servis Perdana / Berikutnya *',
                style: Theme.of(context).textTheme.labelSmall!.copyWith(fontWeight: FontWeight.w700,  color: AppColors.textPrimary),
              ),
              const SizedBox(height: 6),
              InkWell(
                onTap: _pickDate,
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    children: [
                      const Icon(LucideIcons.calendar, size: 18, color: AppColors.primaryPurple),
                      const SizedBox(width: 12),
                      Expanded(child: Text(
                        AppFormatters.tanggal(_tanggalBerikutnya),
                        style: Theme.of(context).textTheme.titleSmall!.copyWith(fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                      )),
                      const Icon(Icons.expand_more, color: AppColors.textSecondary),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // 5. Penanggung Jawab Teknisi
              Text(
                'Penanggung Jawab Teknisi *',
                style: Theme.of(context).textTheme.labelSmall!.copyWith(fontWeight: FontWeight.w700, color: AppColors.textPrimary),
              ),
              const SizedBox(height: 6),
              teknisiListAsync.when(
                data: (items) {
                  final validSelectedId =
                      items.any((t) => t.id == _selectedTeknisiId) ? _selectedTeknisiId : null;
                  return DropdownButtonFormField<int>(
                    initialValue: validSelectedId,
                    isExpanded: true,
                    itemHeight: null,
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                      contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      hintText: 'Pilih penanggung jawab teknisi...',
                    ),
                    items: items.map((t) {
                      final label = t.email.isNotEmpty ? '${t.nama} (${t.email})' : t.nama;
                      return DropdownMenuItem<int>(
                        value: t.id,
                        child: Text(
                          label,
                          style: Theme.of(context).textTheme.bodySmall,
                          overflow: TextOverflow.ellipsis,
                        ),
                      );
                    }).toList(),
                    onChanged: (val) => setState(() => _selectedTeknisiId = val),
                    validator: (val) => val == null ? 'Penanggung jawab teknisi wajib dipilih' : null,
                  );
                },
                loading: () => const LinearProgressIndicator(),
                error: (err, _) => Text(
                  userErrorMessage(err, action: 'memuat daftar teknisi'),
                  style: Theme.of(context).textTheme.bodySmall!.copyWith(color: AppColors.danger),
                ),
              ),
              const SizedBox(height: 14),

              // 6. Catatan / Instruksi
              Text(
                'Catatan / Instruksi Kerja (Opsional)',
                style: Theme.of(context).textTheme.labelSmall!.copyWith(fontWeight: FontWeight.w700,  color: AppColors.textPrimary),
              ),
              const SizedBox(height: 6),
              TextFormField(
                controller: _catatanCtrl,
                maxLines: 2,
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  contentPadding: EdgeInsets.all(12),
                  hintText: 'Petunjuk khusus teknisi saat servis preventif...',
                ),
              ),
              const SizedBox(height: 20),

              // Tombol Simpan
              CustomButton(
                width: double.infinity,
                text: 'Simpan Jadwal Preventif',
                isLoading: _isLoading,
                icon: const Icon(LucideIcons.check, size: 18, color: Colors.white),
                onPressed: _submit,
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }
}
