import 'audit_filter_toolbar.dart';
import '../../../../../core/network/user_error_message.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:simlog_mobile/core/theme/app_colors.dart';
import 'package:simlog_mobile/core/theme/app_shadows.dart';
import 'package:simlog_mobile/features/auth/presentation/providers/auth_provider.dart';
import 'package:simlog_mobile/features/audit/data/models/audit_models.dart';
import 'package:simlog_mobile/features/audit/presentation/providers/audit_provider.dart';
import 'package:simlog_mobile/shared/widgets/app_error_view.dart';
import 'package:simlog_mobile/shared/widgets/app_loading_view.dart';
import 'package:simlog_mobile/shared/widgets/empty_state_view.dart';

/// Tab register temuan audit & CAPA; [onOpenDetail] dipanggil dengan temuan yang diketuk.
class TemuanCapaTab extends ConsumerStatefulWidget {
  final ValueChanged<TemuanCapaModel> onOpenDetail;

  const TemuanCapaTab({super.key, required this.onOpenDetail});

  /// Membuat state tab temuan CAPA.
  @override
  ConsumerState<TemuanCapaTab> createState() => _TemuanCapaTabState();
}

/// State tab temuan CAPA: menyimpan filter status, risiko, dan teks pencarian.
class _TemuanCapaTabState extends ConsumerState<TemuanCapaTab> {
  String? _capaStatus;
  String? _capaRisiko;
  final TextEditingController _capaSearchCtrl = TextEditingController();

  /// Membuang controller pencarian agar tidak bocor memori.
  @override
  void dispose() {
    _capaSearchCtrl.dispose();
    super.dispose();
  }

  void _applyFilter() {
    final search = _capaSearchCtrl.text.trim();
    ref.read(temuanFilterProvider.notifier).state = TemuanFilter(
      status: _capaStatus, risiko: _capaRisiko,
      search: search.isEmpty ? null : search,
    );
  }

  /// Membangun tab register temuan & CAPA: filter status/risiko, pencarian, dan daftar dari [registerTemuanProvider].
  @override
  Widget build(BuildContext context) {
    ref.watch(temuanFilterProvider);
    final temuanAsync = ref.watch(registerTemuanProvider);
    final user = ref.watch(authStateProvider).user;
    final isAuditor = user?.isAuditor ?? false;

    return Column(
      children: [
        AuditFilterToolbar(
          controller: _capaSearchCtrl,
          hint: 'Cari temuan / kode AUD…',
          groups: const {
            'Status': {'': 'Semua Status', 'In Progress': 'In Progress', 'In Review': 'In Review', 'Closed': 'Closed'},
            'Risiko': {'': 'Semua Risiko', 'Mayor': 'Mayor', 'Moderat': 'Moderat', 'Minor': 'Minor'},
          },
          values: [_capaStatus ?? '', _capaRisiko ?? ''],
          defaults: const ['', ''],
          onSearch: _applyFilter,
          onApply: (values) {
            setState(() {
              _capaStatus = values[0].isEmpty ? null : values[0];
              _capaRisiko = values[1].isEmpty ? null : values[1];
            });
            _applyFilter();
          },
        ),
        Expanded(
          child: temuanAsync.when(
            data: (temuans) {
              if (temuans.isEmpty) {
                return const EmptyStateView(
                  icon: LucideIcons.clipboardList,
                  title: 'Register CAPA Bersih',
                  message:
                      'Tidak ditemukan rekaman temuan audit pada kriteria filter saat ini.',
                );
              }

              return RefreshIndicator(
                onRefresh: () async => ref.refresh(registerTemuanProvider),
                child: ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: temuans.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (ctx, i) => _buildTemuanCard(temuans[i], isAuditor),
                ),
              );
            },
            loading: () => const AppLoadingView(),
            error: (err, _) => AppErrorView(
              title: 'Gagal Memuat Register Temuan',
              error: userErrorMessage(err, action: 'memuat register temuan'),
              onRetry: () => ref.refresh(registerTemuanProvider),
            ),
          ),
        ),
      ],
    );
  }

  /// Membangun kartu temuan dengan warna sesuai risiko dan status CAPA; ketuk membuka detail temuan.
  Widget _buildTemuanCard(TemuanCapaModel temuan, bool isAuditor) {
    Color riskColor;
    switch (temuan.tingkatRisiko) {
      case 'Mayor':
        riskColor = AppColors.danger;
        break;
      case 'Moderat':
        riskColor = AppColors.warning;
        break;
      default:
        riskColor = AppColors.tintBlue;
    }

    Color statusColor;
    Color statusBg;
    switch (temuan.statusCapa) {
      case 'Closed':
        statusColor = AppColors.success;
        statusBg = AppColors.success.withValues(alpha: 0.08);
        break;
      case 'In Review':
        statusColor = AppColors.tintViolet;
        statusBg = AppColors.tintVioletBg;
        break;
      default:
        statusColor = temuan.isOverdue ? AppColors.danger : AppColors.warning;
        statusBg = temuan.isOverdue ? AppColors.danger.withValues(alpha: 0.08) : AppColors.warning.withValues(alpha: 0.08);
    }

    final lokasiLabel = temuan.unit != '-'
        ? (temuan.unit.trim().toLowerCase().startsWith('unit')
            ? temuan.unit.trim()
            : 'Unit: ${temuan.unit.trim()}')
        : (temuan.gudang != null && temuan.gudang != '-'
            ? (temuan.gudang!.trim().toLowerCase().startsWith('gudang')
                ? temuan.gudang!.trim()
                : 'Gudang: ${temuan.gudang!.trim()}')
            : 'Sentral');

    return InkWell(
      onTap: () => widget.onOpenDetail(temuan),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
              color: temuan.isOverdue
                  ? AppColors.danger.withValues(alpha: 0.5)
                  : AppColors.border),
          boxShadow: AppShadows.softCard,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    temuan.kode,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontFamily: 'JetBrains Mono',
                      fontWeight: FontWeight.w700,
                      color: AppColors.primaryPurple,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  alignment: WrapAlignment.end,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                      decoration: BoxDecoration(
                        color: riskColor.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: riskColor.withValues(alpha: 0.3)),
                      ),
                      child: Text(
                        temuan.tingkatRisiko,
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
                        temuan.statusCapa,
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: statusColor,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              temuan.objekAudit,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              temuan.ringkasan,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: AppColors.textSecondary,
                height: 1.45,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const Divider(color: AppColors.border, height: 20),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.only(top: 2),
                  child: Icon(LucideIcons.building2, size: 13, color: AppColors.textSecondary),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    lokasiLabel,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        LucideIcons.calendar,
                        size: 13,
                        color: temuan.isOverdue ? AppColors.danger : AppColors.textSecondary,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          'Due: ${temuan.dueDateCapa}',
                          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: temuan.isOverdue ? AppColors.danger : AppColors.textSecondary,
                            fontWeight: temuan.isOverdue ? FontWeight.w700 : FontWeight.w600,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Detail',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: AppColors.primaryPurple,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(width: 2),
                    const Icon(
                      LucideIcons.chevronRight,
                      size: 14,
                      color: AppColors.primaryPurple,
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
