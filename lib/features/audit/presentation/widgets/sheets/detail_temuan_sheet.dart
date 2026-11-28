import '../../../../../core/network/user_error_message.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:simlog_mobile/core/theme/app_colors.dart';
import 'package:simlog_mobile/shared/widgets/app_toast.dart';
import 'package:simlog_mobile/features/audit/data/models/audit_models.dart';
import 'package:simlog_mobile/features/audit/data/repositories/audit_repository.dart';
import 'package:simlog_mobile/features/auth/data/models/user_model.dart';
import 'package:simlog_mobile/features/audit/presentation/providers/audit_provider.dart';

/// Auditee berhak menindaklanjuti temuan: super admin, admin logistik, atau pegawai unit/gudang yang diperiksa.
bool canTindakLanjutTemuan(UserModel? user, TemuanCapaModel t) {
  if (user == null) return false;
  if (user.isSuperAdmin || user.hasRole('admin_logistik')) return true;
  return (t.unitId != null && t.unitId == user.unit?.id) ||
      (t.gudangId != null && t.gudangId == user.gudang?.id);
}

/// Auditor dan super admin boleh mengevaluasi/closing temuan.
bool canEvaluasiTemuan(UserModel? user) => user != null && (user.isAuditor || user.isSuperAdmin);

/// Bottom sheet detail temuan CAPA; auditee mengisi tindak lanjut, auditor mengevaluasi closing.
class DetailTemuanSheet extends ConsumerStatefulWidget {
  final TemuanCapaModel temuan;
  final bool canTindakLanjut;
  final bool canEvaluasi;

  const DetailTemuanSheet({
    super.key,
    required this.temuan,
    required this.canTindakLanjut,
    required this.canEvaluasi,
  });

  /// Membuat state sheet detail temuan.
  @override
  ConsumerState<DetailTemuanSheet> createState() => _DetailTemuanSheetState();
}

/// State sheet detail temuan: mengelola input tindak lanjut/evaluasi dan status loading.
class _DetailTemuanSheetState extends ConsumerState<DetailTemuanSheet> {
  final TextEditingController _analisisCtrl = TextEditingController();
  final TextEditingController _tindakanCtrl = TextEditingController();
  final TextEditingController _evaluasiCtrl = TextEditingController();
  String _hasilEvaluasi = 'Closed';
  bool _isLoading = false;
  static const int _maxBerkas = 5;
  final ImagePicker _picker = ImagePicker();
  final List<XFile> _picked = [];
  late List<String> _bukti;

  /// Form tindak lanjut hanya aktif untuk auditee berhak saat status In Progress.
  bool get _bisaTindakLanjut => widget.canTindakLanjut && widget.temuan.statusCapa == 'In Progress';

  /// Mengisi controller dengan data tindak lanjut/evaluasi yang sudah ada pada temuan.
  @override
  void initState() {
    super.initState();
    _analisisCtrl.text = widget.temuan.analisisPenyebab ?? '';
    _tindakanCtrl.text = widget.temuan.tindakanPerbaikan ?? '';
    _evaluasiCtrl.text = widget.temuan.catatanEvaluasi ?? '';
    _bukti = List.of(widget.temuan.buktiPerbaikan);
  }

  /// Membuang semua [TextEditingController] agar tidak bocor memori.
  @override
  void dispose() {
    _analisisCtrl.dispose();
    _tindakanCtrl.dispose();
    _evaluasiCtrl.dispose();
    super.dispose();
  }

  /// Auditee mengirim analisis penyebab dan tindakan perbaikan (min. 10 karakter) ke auditor lalu menyegarkan data.
  Future<void> _submitTindakLanjut() async {
    if (_analisisCtrl.text.trim().length < 10 || _tindakanCtrl.text.trim().length < 10) {
      AppToast.error(context, 'Analisis dan tindakan perbaikan minimal 10 karakter.');
      return;
    }

    setState(() => _isLoading = true);
    try {
      final repo = ref.read(auditRepositoryProvider);
      if (_picked.isNotEmpty) {
        final tersimpan = await repo.uploadBuktiTemuan(widget.temuan.id, List.of(_picked));
        _picked.clear();
        if (mounted) setState(() => _bukti = tersimpan);
      }
      await repo.tindakLanjutTemuan(
        widget.temuan.id,
        analisisPenyebab: _analisisCtrl.text.trim(),
        tindakanPerbaikan: _tindakanCtrl.text.trim(),
      );

      if (mounted) {
        AppToast.success(context, 'Tindak lanjut berhasil dikirimkan ke auditor!');
        Navigator.pop(context, true);
        ref.invalidate(registerTemuanProvider);
        ref.invalidate(capaMenungguCountProvider);
        ref.invalidate(auditSummaryProvider);
      }
    } catch (e) {
      if (mounted) {
        AppToast.error(context, userErrorMessage(e, action: 'mengirimkan tindak lanjut'));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  /// Memilih foto dari galeri atau kamera sebagai bukti perbaikan (maksimal [_maxBerkas] lampiran).
  Future<void> _pilihBukti() async {
    if (_picked.length >= _maxBerkas) {
      AppToast.error(context, 'Maksimal $_maxBerkas lampiran.');
      return;
    }
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(LucideIcons.image),
              title: const Text('Galeri'),
              onTap: () => Navigator.pop(ctx, ImageSource.gallery),
            ),
            ListTile(
              leading: const Icon(LucideIcons.camera),
              title: const Text('Kamera'),
              onTap: () => Navigator.pop(ctx, ImageSource.camera),
            ),
          ],
        ),
      ),
    );
    if (source == null) return;
    try {
      if (source == ImageSource.camera) {
        final foto = await _picker.pickImage(
            source: source, maxWidth: 1600, maxHeight: 1600, imageQuality: 85);
        if (foto != null && mounted) setState(() => _picked.add(foto));
      } else {
        // Tanpa `limit`: image_picker menolak limit < 2; sisa kuota dipotong dengan take().
        final fotos = await _picker.pickMultiImage(maxWidth: 1600, maxHeight: 1600, imageQuality: 85);
        if (mounted) {
          setState(() => _picked.addAll(fotos.take(_maxBerkas - _picked.length)));
        }
      }
    } catch (e) {
      if (mounted) AppToast.error(context, userErrorMessage(e, action: 'mengambil berkas'));
    }
  }

  /// Auditor menyimpan hasil evaluasi closing (validasi catatan min. 5 karakter) lalu menyegarkan register dan ringkasan.
  Future<void> _submitEvaluasi() async {
    if (_evaluasiCtrl.text.trim().length < 5) {
      AppToast.error(context, 'Catatan evaluasi minimal 5 karakter.');
      return;
    }

    setState(() => _isLoading = true);
    try {
      final repo = ref.read(auditRepositoryProvider);
      await repo.evaluasiTemuan(
        widget.temuan.id,
        hasilEvaluasi: _hasilEvaluasi,
        catatanEvaluasi: _evaluasiCtrl.text.trim(),
      );

      if (mounted) {
        AppToast.success(context, 'Evaluasi closing berhasil disimpan ($_hasilEvaluasi)!');
        Navigator.pop(context, true);
        ref.invalidate(registerTemuanProvider);
        ref.invalidate(auditSummaryProvider);
      }
    } catch (e) {
      if (mounted) {
        AppToast.error(context, userErrorMessage(e, action: 'menyimpan evaluasi'));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  /// Membangun satu baris metadata label-nilai sejajar pada kartu informasi temuan.
  Widget _buildInfoRow(BuildContext context, String label, String value, {Color? valueColor}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 4,
          child: Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          flex: 6,
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: valueColor ?? AppColors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  /// Membangun blok teks baca-saja berlabel jelas dan kontras tinggi (untuk CAPA selesai/review).
  Widget _buildReadOnlyField(BuildContext context, {required String label, required String value}) {
    final trimmed = value.trim();
    final isEmpty = trimmed.isEmpty || trimmed == '-';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: AppColors.textSecondary,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.canvas,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
          ),
          child: Text(
            isEmpty ? 'Belum diisi' : trimmed,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: isEmpty ? AppColors.textMuted : AppColors.textPrimary,
              fontStyle: isEmpty ? FontStyle.italic : FontStyle.normal,
              height: 1.45,
            ),
          ),
        ),
      ],
    );
  }

  /// Membangun sheet detail temuan: info temuan, form tindak lanjut auditee, atau form evaluasi auditor.
  @override
  Widget build(BuildContext context) {
    final t = widget.temuan;

    final Color riskColor = switch (t.tingkatRisiko) {
      'Mayor' => AppColors.danger,
      'Moderat' => AppColors.warning,
      _ => AppColors.tintBlue,
    };

    final (Color statusColor, Color statusBg) = switch (t.statusCapa) {
      'Closed' => (AppColors.success, AppColors.success.withValues(alpha: 0.1)),
      'In Review' => (AppColors.tintViolet, AppColors.tintVioletBg),
      _ => t.isOverdue
          ? (AppColors.danger, AppColors.danger.withValues(alpha: 0.1))
          : (AppColors.warning, AppColors.warning.withValues(alpha: 0.1)),
    };

    final lokasiParts = <String>[];
    if (t.unit != '-' && t.unit.trim().isNotEmpty) {
      lokasiParts.add(t.unit.trim());
    }
    if (t.gudang != null && t.gudang != '-' && t.gudang!.trim().isNotEmpty) {
      lokasiParts.add(t.gudang!.trim());
    }
    final lokasiText = lokasiParts.isEmpty ? 'Sentral' : lokasiParts.join(' • ');

    return Container(
      height: MediaQuery.of(context).size.height * 0.88,
      padding: EdgeInsets.fromLTRB(20, 12, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        children: [
          Container(
            width: 36,
            height: 4,
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: AppColors.border,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Row(
            children: [
              Expanded(
                child: Text(
                  t.kode,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontFamily: 'JetBrains Mono',
                    color: AppColors.primaryPurple,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                icon: const Icon(LucideIcons.x, size: 18),
                tooltip: 'Tutup',
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          const Divider(height: 1, color: AppColors.border),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.only(top: 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: riskColor.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: riskColor.withValues(alpha: 0.3)),
                        ),
                        child: Text(
                          'Risiko ${t.tingkatRisiko}',
                          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: riskColor,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: statusBg,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          t.statusCapa,
                          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: statusColor,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    t.objekAudit,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.canvas,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      children: [
                        _buildInfoRow(context, 'Lokasi', lokasiText),
                        const Divider(height: 16, color: AppColors.border),
                        _buildInfoRow(context, 'Auditor', t.auditor),
                        if (t.tanggalAudit != '-' && t.tanggalAudit.trim().isNotEmpty) ...[
                          const Divider(height: 16, color: AppColors.border),
                          _buildInfoRow(context, 'Tanggal Audit', t.tanggalAudit),
                        ],
                        if (t.dueDateCapa != '-' && t.dueDateCapa.trim().isNotEmpty) ...[
                          const Divider(height: 16, color: AppColors.border),
                          _buildInfoRow(
                            context,
                            'Batas CAPA',
                            t.dueDateCapa,
                            valueColor: t.isOverdue ? AppColors.danger : AppColors.textPrimary,
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  _buildReadOnlyField(
                    context,
                    label: 'Deskripsi Temuan',
                    value: t.ringkasan,
                  ),
                  const SizedBox(height: 18),
                  const Divider(height: 1, color: AppColors.border),
                  const SizedBox(height: 14),

                  // Bagian Tindak Lanjut Auditee: aktif hanya bagi auditee berhak saat status In Progress.
                  Text(
                    'Tindak Lanjut Auditee (Penyebab & Solusi)',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (t.statusCapa == 'In Progress' && !widget.canTindakLanjut)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.canvas,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Text(
                        'Menunggu respon auditee',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    )
                  else if (!_bisaTindakLanjut) ...[
                    _buildReadOnlyField(
                      context,
                      label: 'Analisis Akar Penyebab (Root Cause)',
                      value: _analisisCtrl.text,
                    ),
                    const SizedBox(height: 12),
                    _buildReadOnlyField(
                      context,
                      label: 'Tindakan Perbaikan & Pencegahan (CAPA)',
                      value: _tindakanCtrl.text,
                    ),
                    if (_bukti.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Text(
                        'Bukti Perbaikan Tersimpan',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      for (final b in _bukti)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Row(
                            children: [
                              const Icon(LucideIcons.paperclip, size: 13, color: AppColors.textSecondary),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  b.split('/').last,
                                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ] else ...[
                    Text(
                      'Analisis Akar Penyebab (Root Cause) *',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _analisisCtrl,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        border: OutlineInputBorder(),
                        hintText: 'Jelaskan akar penyebab terjadinya temuan...',
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Tindakan Perbaikan & Pencegahan (CAPA) *',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _tindakanCtrl,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        border: OutlineInputBorder(),
                        hintText: 'Jelaskan langkah perbaikan dan pencegahan...',
                      ),
                    ),
                    if (_bukti.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Text('Bukti Perbaikan Tersimpan',
                          style: Theme.of(context).textTheme.labelMedium),
                      for (final b in _bukti)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Text('• ${b.split('/').last}',
                              style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.textSecondary)),
                        ),
                    ],
                    const SizedBox(height: 10),
                    for (var i = 0; i < _picked.length; i++)
                      Row(
                        children: [
                          const Icon(LucideIcons.paperclip, size: 14),
                          const SizedBox(width: 6),
                          Expanded(
                              child: Text(_picked[i].name,
                                  style: Theme.of(context).textTheme.bodySmall, overflow: TextOverflow.ellipsis)),
                          IconButton(
                            icon: const Icon(LucideIcons.x, size: 14),
                            tooltip: 'Hapus lampiran',
                            onPressed: _isLoading ? null : () => setState(() => _picked.removeAt(i)),
                          ),
                        ],
                      ),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: _isLoading ? null : _pilihBukti,
                        icon: const Icon(LucideIcons.paperclip, size: 14),
                        label: const Text('Lampirkan Foto/Berkas'),
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _isLoading ? null : _submitTindakLanjut,
                        icon: const Icon(LucideIcons.send, size: 14, color: AppColors.surface),
                        label: Text('Kirim Tindak Lanjut',
                            style: Theme.of(context).textTheme.labelLarge?.copyWith(color: AppColors.surface)),
                        style: ElevatedButton.styleFrom(backgroundColor: AppColors.tintBlue),
                      ),
                    ),
                  ],

                  // Catatan Evaluasi Auditor (tampil baca-saja bagi auditee bila sudah ada)
                  if (!widget.canEvaluasi &&
                      t.catatanEvaluasi != null &&
                      t.catatanEvaluasi!.trim().isNotEmpty &&
                      t.catatanEvaluasi!.trim() != '-') ...[
                    const SizedBox(height: 18),
                    const Divider(height: 1, color: AppColors.border),
                    const SizedBox(height: 14),
                    _buildReadOnlyField(
                      context,
                      label: t.evaluator != '-'
                          ? 'Catatan Evaluasi Auditor (${t.evaluator})'
                          : 'Catatan Evaluasi Auditor',
                      value: t.catatanEvaluasi!,
                    ),
                  ],

                  // Bagian Evaluasi Closing (hanya auditor / super admin)
                  if (widget.canEvaluasi) ...[
                    const SizedBox(height: 18),
                    const Divider(height: 1, color: AppColors.border),
                    const SizedBox(height: 14),
                    Text(
                      'Evaluasi Closing Auditor SPI',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: AppColors.primaryPurple,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Keputusan Evaluasi',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<String>(
                      initialValue: _hasilEvaluasi,
                      isExpanded: true,
                      isDense: false,
                      itemHeight: null,
                      decoration: const InputDecoration(border: OutlineInputBorder()),
                      items: const [
                        DropdownMenuItem(
                          value: 'Closed',
                          child: Padding(
                            padding: EdgeInsets.symmetric(vertical: 8),
                            child: Text('Closed (Puas & Masalah Selesai)'),
                          ),
                        ),
                        DropdownMenuItem(
                          value: 'In Progress',
                          child: Padding(
                            padding: EdgeInsets.symmetric(vertical: 8),
                            child: Text('In Progress (Tolak / Perlu Perbaikan Lanjut)'),
                          ),
                        ),
                      ],
                      onChanged: (val) {
                        if (val != null) setState(() => _hasilEvaluasi = val);
                      },
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Catatan Rekomendasi Evaluator',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _evaluasiCtrl,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        border: OutlineInputBorder(),
                        hintText: 'Catatan rekomendasi evaluator...',
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _isLoading ? null : _submitEvaluasi,
                        icon: const Icon(LucideIcons.checkCheck, size: 14, color: AppColors.surface),
                        label: Text('Simpan Evaluasi Auditor',
                            style: Theme.of(context).textTheme.labelLarge?.copyWith(color: AppColors.surface)),
                        style: ElevatedButton.styleFrom(backgroundColor: AppColors.primaryPurple),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
