import '../../../../core/network/user_error_message.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../core/network/api_response.dart';
import '../../../../core/offline/offline_providers.dart';
import '../../../../core/offline/offline_queue.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/app_toast.dart';
import '../../../../shared/widgets/custom_button.dart';
import '../../data/models/stock_opname_model.dart';
import '../../data/repositories/persediaan_repository.dart';

/// Layar input hitung fisik untuk satu sesi stock opname ([opname]).
class HitungFisikOpnameScreen extends StatefulWidget {
  final StokOpnameSesiModel opname;

  /// Membuat layar hitung fisik untuk sesi [opname].
  const HitungFisikOpnameScreen({super.key, required this.opname});

  /// Membuat state layar hitung fisik.
  @override
  State<HitungFisikOpnameScreen> createState() => _HitungFisikOpnameScreenState();
}

/// State layar hitung fisik; mengelola controller jumlah fisik per detail dan status penyimpanan.
class _HitungFisikOpnameScreenState extends State<HitungFisikOpnameScreen> {
  final Map<int, TextEditingController> _controllers = {};
  bool _isSaving = false;

  /// Menyiapkan satu controller input per detail opname, diisi jumlah fisik yang sudah ada.
  @override
  void initState() {
    super.initState();
    for (final d in widget.opname.details) {
      _controllers[d.id] = TextEditingController(
        text: d.jumlahFisik != null ? d.jumlahFisik.toString() : '',
      );
    }
  }

  /// Membuang semua controller input agar tidak bocor memori.
  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  /// Mengirim hasil hitung fisik; [finalisasi] `true` mengunci sesi dan menerbitkannya ke otorisasi, `false` hanya simpan sementara.
  Future<void> _submitCount(bool finalisasi) async {
    setState(() => _isSaving = true);
    final List<Map<String, dynamic>> items = [];
    for (final d in widget.opname.details) {
      final text = _controllers[d.id]?.text.trim() ?? '';
      final fisik = int.tryParse(text) ?? 0;
      items.add({
        'detail_id': d.id,
        'jumlah_fisik': fisik,
        'catatan': d.catatan,
      });
    }

    try {
      final container = ProviderScope.containerOf(context, listen: false);
      await container.read(persediaanRepositoryProvider).simpanHitungFisik(
            opnameId: widget.opname.id,
            items: items,
            finalisasi: finalisasi,
          );

      if (!mounted) return;
      AppToast.success(context, finalisasi
          ? 'Sesi opname telah difinalisasi dan diterbitkan ke otorisasi penyesuaian.'
          : 'Hasil hitung fisik berhasil disimpan sementara.');
      Navigator.pop(context, true);
    } catch (e) {
      if (e is ApiException && e.isNetworkError) {
        final container = ProviderScope.containerOf(context, listen: false);
        await container.read(offlineQueueCountProvider.notifier).enqueue(
          OfflineMutation.jenisHitungFisik,
          {
            'opname_id': widget.opname.id,
            'items': items,
            'finalisasi': finalisasi,
          },
        );
        if (!mounted) return;
        AppToast.info(context, 'Tidak ada koneksi. Disimpan, akan dikirim otomatis saat online.');
        Navigator.pop(context, true);
        return;
      }
      if (!mounted) return;
      setState(() => _isSaving = false);
      AppToast.error(context, userErrorMessage(e, action: 'menyimpan hasil hitung fisik'));
    }
  }

  /// Menyusun UI hitung fisik: daftar detail batch dengan input jumlah fisik serta tombol simpan sementara/finalisasi.
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: AppBar(
        title: Text('Hitung: ${widget.opname.kode}'),
      ),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              color: AppColors.surface,
              child: Row(
                children: [
                  const Icon(LucideIcons.info, size: 16, color: AppColors.tintBlue),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Masukkan jumlah fisik riil di rak untuk setiap batch komoditas.',
                      style: Theme.of(context).textTheme.bodySmall!.copyWith(color: AppColors.textSecondary),
                    ),
                  ),
                ],
              ),
            ),
            const Divider(color: AppColors.border, height: 1),
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: widget.opname.details.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (ctx, idx) {
                  final d = widget.opname.details[idx];
                  final controller = _controllers[d.id]!;
                  final rakLabel = d.lokasiRak.trim().isEmpty || d.lokasiRak.trim() == '-'
                      ? 'Tanpa Rak'
                      : (d.lokasiRak.trim().toLowerCase().startsWith('rak')
                          ? d.lokasiRak.trim()
                          : 'Rak: ${d.lokasiRak.trim()}');

                  return Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: AppColors.tintVioletBg,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            d.nomorBatch,
                            style: Theme.of(context).textTheme.labelSmall!.copyWith(
                              fontWeight: FontWeight.w700,
                              fontFamily: 'JetBrains Mono',
                              color: AppColors.primaryPurple,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          d.namaBarang,
                          style: Theme.of(context).textTheme.titleSmall!.copyWith(
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Padding(
                              padding: EdgeInsets.only(top: 2),
                              child: Icon(
                                LucideIcons.mapPin,
                                size: 13,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            const SizedBox(width: 5),
                            Expanded(
                              child: Text(
                                rakLabel,
                                style: Theme.of(context).textTheme.bodySmall!.copyWith(
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const Divider(color: AppColors.border, height: 22),
                        LayoutBuilder(
                          builder: (context, constraints) {
                            final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
                            final sideBySide = constraints.maxWidth >= 240 * textScale;

                            final bukuColumn = Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Stok Buku',
                                  style: Theme.of(context).textTheme.labelSmall!.copyWith(
                                    color: AppColors.textSecondary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Container(
                                  width: double.infinity,
                                  constraints: const BoxConstraints(minHeight: 46),
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                                  decoration: BoxDecoration(
                                    color: AppColors.surfaceSecondary,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(color: AppColors.border),
                                  ),
                                  alignment: Alignment.centerLeft,
                                  child: Text(
                                    '${d.jumlahSistem} ${d.satuan}',
                                    style: Theme.of(context).textTheme.titleSmall!.copyWith(
                                      fontWeight: FontWeight.w700,
                                      fontFamily: 'JetBrains Mono',
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                ),
                              ],
                            );

                            final fisikColumn = Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Fisik Riil (${d.satuan})',
                                  style: Theme.of(context).textTheme.labelSmall!.copyWith(
                                    color: AppColors.textPrimary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                TextField(
                                  controller: controller,
                                  keyboardType: TextInputType.number,
                                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                                  style: Theme.of(context).textTheme.titleSmall!.copyWith(
                                    fontWeight: FontWeight.w700,
                                    fontFamily: 'JetBrains Mono',
                                    color: AppColors.textPrimary,
                                  ),
                                  decoration: InputDecoration(
                                    hintText: '0',
                                    filled: true,
                                    fillColor: AppColors.surface,
                                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                                    enabledBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                      borderSide: const BorderSide(color: AppColors.border),
                                    ),
                                    focusedBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                      borderSide: const BorderSide(color: AppColors.primaryPurple, width: 1.5),
                                    ),
                                  ),
                                ),
                              ],
                            );

                            if (!sideBySide) {
                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  bukuColumn,
                                  const SizedBox(height: 10),
                                  fisikColumn,
                                ],
                              );
                            }

                            return Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(flex: 4, child: bukuColumn),
                                const SizedBox(width: 10),
                                Expanded(flex: 5, child: fisikColumn),
                              ],
                            );
                          },
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            // Bottom Sticky Bar - Full Width White Background
            Container(
              width: double.infinity,
              decoration: const BoxDecoration(
                color: AppColors.surface,
                border: Border(top: BorderSide(color: AppColors.border, width: 1.0)),
              ),
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: _isSaving ? null : () => _submitCount(false),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          child: const Text('Simpan Draf'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: CustomButton(
                          text: 'Finalisasi Sesi',
                          isLoading: _isSaving,
                          onPressed: () => _submitCount(true),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
