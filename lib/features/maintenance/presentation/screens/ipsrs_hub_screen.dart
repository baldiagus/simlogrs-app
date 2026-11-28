import 'package:flutter/material.dart';
import '../../../../core/network/user_error_message.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/app_error_view.dart';
import '../../../../shared/widgets/app_filter_chip_bar.dart';
import '../../../../shared/widgets/app_loading_view.dart';
import '../../../../shared/widgets/app_search_bar.dart';
import '../../../../shared/widgets/app_toast.dart';
import '../../../../shared/widgets/empty_state_view.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../dashboard/presentation/providers/dashboard_provider.dart';
import '../providers/tiket_maintenance_provider.dart';
import '../providers/maintenance_provider.dart';
import '../widgets/tiket_card_item.dart';
import '../widgets/disposisi_spk_sheet.dart';
import 'lapor_cepat_screen.dart';
import 'spk_list_screen.dart';
import 'jadwal_preventif_screen.dart';
import 'rekam_medis_katalog_screen.dart';
class IpsrsHubScreen extends ConsumerStatefulWidget {
  /// Membuat IpsrsHubScreen.
  const IpsrsHubScreen({super.key});

  /// Membuat state mutable untuk widget ini.
  @override
  ConsumerState<IpsrsHubScreen> createState() => _IpsrsHubScreenState();
}

class _IpsrsHubScreenState extends ConsumerState<IpsrsHubScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _canViewSpk = false;

  String _statusFilter = 'SEMUA';
  String _prioritasFilter = 'SEMUA';
  String _searchKeyword = '';


  /// Inisialisasi state awal layar/sheet.
  @override
  void initState() {
    super.initState();
    final user = ref.read(authStateProvider).user;
    _canViewSpk = (user?.can('page_AdminLogistikDashboard') ?? false) ||
        (user?.can('view_any_pemeliharaan::spk::perbaikan') ?? false) ||
        (user?.hasRole('teknisi') ?? false) ||
        (user?.hasRole('kepala_teknisi') ?? false) ||
        (user?.hasRole('admin_logistik') ?? false) ||
        (user?.hasRole('super_admin') ?? false);
    final isKepalaTeknisi = user?.isKepalaTeknisi ?? false;
    final tabCount = isKepalaTeknisi ? 2 : (_canViewSpk ? 3 : 1);
    _tabController = TabController(length: tabCount, vsync: this);
  }
  /// Bersihkan controller dan resource saat widget dilepas.
  @override
  void dispose() {
    _tabController.dispose();

    super.dispose();
  }

  /// Parameter filter tiket (status, prioritas, pencarian) dari state UI saat ini.
  TiketFilterParams get _filterParams => TiketFilterParams(
        status: _statusFilter,
        prioritas: _prioritasFilter,
        cari: _searchKeyword,
      );

  /// Membangun tampilan _IpsrsHubScreenState.
  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authStateProvider).user;
    final isTeknisi = user?.isTeknisi ?? false;
    final isKepalaTeknisi = user?.isKepalaTeknisi ?? false;
    final canDisposisi = isKepalaTeknisi || (user?.isAdminLogistik ?? false) || (user?.hasRole('super_admin') ?? false);
    final expectedLength = isKepalaTeknisi ? 2 : (_canViewSpk ? 3 : 1);
    if (_tabController.length != expectedLength) {
      _tabController.dispose();
      _tabController = TabController(length: expectedLength, vsync: this);
    }

    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: AppBar(
        title: Text(isKepalaTeknisi ? 'Pusat Komando IPSRS' : (isTeknisi ? 'Pekerjaan Teknisi IPSRS' : 'Lapor Kerusakan & IPSRS')),
        actions: [
          if (_canViewSpk)
            IconButton(
              icon: const Icon(LucideIcons.stethoscope, size: 20),
              tooltip: 'Rekam Medis Aset',
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const RekamMedisKatalogScreen()),
                );
              },
            ),
          IconButton(
            icon: const Icon(LucideIcons.refreshCw, size: 18),
            tooltip: 'Segarkan',
            onPressed: () {
              ref.invalidate(daftarTiketUnitProvider);
            },
          ),
        ],
        bottom: _canViewSpk
            ? TabBar(
                controller: _tabController,
                isScrollable: true,
                tabAlignment: TabAlignment.start,
                indicatorColor: AppColors.primaryPurple,
                indicatorWeight: 3,
                labelColor: AppColors.primaryPurple,
                unselectedLabelColor: AppColors.textSecondary,
                labelStyle: Theme.of(context).textTheme.titleSmall!.copyWith(fontWeight: FontWeight.w700),
                tabs: isKepalaTeknisi
                    ? const [
                        Tab(
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(LucideIcons.clipboardList, size: 15),
                              SizedBox(width: 5),
                              Text('Tiket Masuk', maxLines: 1, overflow: TextOverflow.ellipsis),
                            ],
                          ),
                        ),
                        Tab(
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(LucideIcons.wrench, size: 15),
                              SizedBox(width: 5),
                              Text('Semua SPK', maxLines: 1, overflow: TextOverflow.ellipsis),
                            ],
                          ),
                        ),
                      ]
                    : isTeknisi
                    ? const [
                        Tab(
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(LucideIcons.wrench, size: 15),
                              SizedBox(width: 5),
                              Text('Tugas SPK', maxLines: 1, overflow: TextOverflow.ellipsis),
                            ],
                          ),
                        ),
                        Tab(
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(LucideIcons.calendarClock, size: 15),
                              SizedBox(width: 5),
                              Text('Preventif', maxLines: 1, overflow: TextOverflow.ellipsis),
                            ],
                          ),
                        ),
                        Tab(
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(LucideIcons.clipboardList, size: 15),
                              SizedBox(width: 5),
                              Text('Tiket Masuk', maxLines: 1, overflow: TextOverflow.ellipsis),
                            ],
                          ),
                        ),
                      ]
                    : const [
                        Tab(
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(LucideIcons.clipboardList, size: 15),
                              SizedBox(width: 5),
                              Text('Tiket Unit', maxLines: 1, overflow: TextOverflow.ellipsis),
                            ],
                          ),
                        ),
                        Tab(
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(LucideIcons.wrench, size: 15),
                              SizedBox(width: 5),
                              Text('SPK Teknisi', maxLines: 1, overflow: TextOverflow.ellipsis),
                            ],
                          ),
                        ),
                        Tab(
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(LucideIcons.calendarClock, size: 15),
                              SizedBox(width: 5),
                              Text('Preventif', maxLines: 1, overflow: TextOverflow.ellipsis),
                            ],
                          ),
                        ),
                      ],
              )
            : null,
      ),
      floatingActionButton: isTeknisi
          ? null
          : FloatingActionButton.extended(
              heroTag: null,
              onPressed: () async {
                final created = await Navigator.push<bool>(
                  context,
                  MaterialPageRoute(builder: (_) => const LaporCepatScreen()),
                );
                if (created == true) {
                  ref.invalidate(daftarTiketUnitProvider);
                  ref.invalidate(dashboardSummaryProvider);
                }
              },
              backgroundColor: AppColors.primaryPurple,
              foregroundColor: Colors.white,
              icon: const Icon(LucideIcons.plus, size: 18),
              label: Text('Lapor Kerusakan', style: Theme.of(context).textTheme.labelLarge!.copyWith(color: Colors.white, fontWeight: FontWeight.w700)),
            ),
      body: _canViewSpk
          ? TabBarView(
              controller: _tabController,
              children: isKepalaTeknisi
                  ? [
                      _buildTiketUnitView(hideSearchBar: true, canDisposisi: canDisposisi),
                      const SpkListScreen(isEmbedded: true),
                    ]
                  : isTeknisi
                  ? [
                      const SpkListScreen(isEmbedded: true, allowedStatuses: ['DITUGASKAN']),
                      const JadwalPreventifScreen(isEmbedded: true),
                      _buildTiketUnitView(canDisposisi: canDisposisi),
                    ]
                  : [
                      _buildTiketUnitView(canDisposisi: canDisposisi),
                      const SpkListScreen(isEmbedded: true, allowedStatuses: ['DITUGASKAN']),
                      const JadwalPreventifScreen(isEmbedded: true),
                    ],
            )
          : _buildTiketUnitView(canDisposisi: canDisposisi),
    );
  }

  /// Tampilan tab tiket unit lengkap dengan pencarian, filter, dan daftar tiket.
  Widget _buildTiketUnitView({bool hideSearchBar = false, bool canDisposisi = false}) {
    final tiketListAsync = ref.watch(daftarTiketUnitProvider(_filterParams));

    return Column(
      children: [
        // Search & Filters Toolbar
        Container(
          color: AppColors.surface,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Search input
              if (!hideSearchBar) ...[
                AppSearchBar(
                  hint: 'Cari kode tiket, nama alat, keluhan...',
                  onChanged: (v) => setState(() => _searchKeyword = v.trim()),
                  onClear: () => setState(() => _searchKeyword = ''),
                ),
                const SizedBox(height: 10),
              ],
              AppFilterChipBar<String>(
                padding: EdgeInsets.zero,
                selected: _statusFilter,
                onSelected: (val) => setState(() => _statusFilter = val),
                options: const [
                  AppFilterOption(label: 'Semua Status', value: 'SEMUA'),
                  AppFilterOption(label: 'DILAPORKAN', value: 'DILAPORKAN'),
                  AppFilterOption(label: 'DITUGASKAN', value: 'DITUGASKAN'),
                  AppFilterOption(label: 'SEDANG DIKERJAKAN', value: 'SEDANG_DIKERJAKAN'),
                  AppFilterOption(label: 'UJI FUNGSI', value: 'UJI_FUNGSI'),
                  AppFilterOption(label: 'SELESAI', value: 'SELESAI'),
                  AppFilterOption(label: 'DIBATALKAN', value: 'DIBATALKAN'),
                ],
              ),
              const SizedBox(height: 6),

              // Filter Prioritas Pills
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('Prioritas: ', style: Theme.of(context).textTheme.labelSmall!.copyWith(color: AppColors.textSecondary, fontWeight: FontWeight.bold)),
                    const SizedBox(width: 4),
                    _buildPrioritasPill('SEMUA', 'Semua'),
                    const SizedBox(width: 6),
                    _buildPrioritasPill('CITO', 'CITO (Darurat)', color: AppColors.danger),
                    const SizedBox(width: 6),
                    _buildPrioritasPill('TINGGI', 'Tinggi', color: AppColors.warning),
                    const SizedBox(width: 6),
                    _buildPrioritasPill('SEDANG', 'Sedang', color: AppColors.tintBlue),
                    const SizedBox(width: 6),
                    _buildPrioritasPill('RENDAH', 'Rendah'),
                  ],
                ),
              ),
            ],
          ),
        ),
        const Divider(height: 1, color: AppColors.border),

        // List View
        Expanded(
          child: RefreshIndicator(
            color: AppColors.primaryPurple,
            onRefresh: () async => ref.invalidate(daftarTiketUnitProvider),
            child: tiketListAsync.when(
              data: (list) {
                if (list.isEmpty) {
                  return SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    child: SizedBox(
                      height: MediaQuery.of(context).size.height * 0.6,
                      child: EmptyStateView(
                        icon: LucideIcons.clipboardCheck,
                        title: 'Tidak Ada Tiket Kerusakan',
                        message: 'Belum ada laporan kerusakan sarana yang sesuai pada ruangan Anda.',
                        action: ElevatedButton.icon(
                          onPressed: () async {
                            final created = await Navigator.push<bool>(
                              context,
                              MaterialPageRoute(builder: (_) => const LaporCepatScreen()),
                            );
                            if (created == true) {
                              ref.invalidate(daftarTiketUnitProvider);
                              ref.invalidate(dashboardSummaryProvider);
                            }
                          },
                          icon: const Icon(LucideIcons.plus, size: 16),
                          label: const Text('Buat Laporan Baru'),
                        ),
                      ),
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
                  itemCount: list.length,
                  itemBuilder: (context, index) {
                    final item = list[index];
                    return TiketCardItem(
                      item: item,
                      onDisposisiTap: canDisposisi
                          ? () async {
                              final created = await DisposisiSpkSheet.show(
                                context,
                                tiketId: item.id,
                                kodeTiket: item.kode,
                                namaAset: item.aset['nama']?.toString() ?? 'Sarana Medis',
                                unitPelapor: item.unit,
                                prioritas: item.prioritas,
                                keluhan: item.deskripsiMasalah,
                              );
                              if (created == true) {
                                ref.invalidate(daftarTiketUnitProvider);
                                ref.invalidate(spkListProvider);
                                ref.invalidate(dashboardSummaryProvider);
                              }
                            }
                          : null,
                      onCancelTap: () async {
                        final ok = await ref.read(tiketActionProvider.notifier).batalkanTiket(item.id);
                        if (!context.mounted) return;
                        final s = ref.read(tiketActionProvider);
                        if (ok) {
                          AppToast.success(context, s.successMessage ?? 'Dibatalkan');
                        } else {
                          AppToast.error(context, s.errorMessage ?? 'Gagal');
                        }
                      },
                    );
                  },
                );
              },
              loading: () => const AppLoadingView(),
              error: (err, _) => AppErrorView(
                title: 'Gagal Memuat Tiket Kerusakan',
                error: userErrorMessage(err, action: 'memuat daftar tiket'),
                onRetry: () => ref.invalidate(daftarTiketUnitProvider),
              ),
            ),
          ),
        ),
      ],
    );
  }


  /// Pill filter prioritas yang bisa diklik untuk memfilter daftar tiket.
  Widget _buildPrioritasPill(String val, String label, {Color? color}) {
    final isSelected = _prioritasFilter == val;
    final effectiveColor = color ?? AppColors.textPrimary;

    return InkWell(
      onTap: () => setState(() => _prioritasFilter = val),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: isSelected ? effectiveColor.withValues(alpha: 0.15) : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? effectiveColor : AppColors.border,
            width: isSelected ? 1.5 : 1.0,
          ),
        ),
        child: Text(
          label,
          style: Theme.of(context).textTheme.labelSmall!.copyWith(
            fontWeight: isSelected ? FontWeight.w800 : FontWeight.w500,
            color: isSelected ? effectiveColor : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}
