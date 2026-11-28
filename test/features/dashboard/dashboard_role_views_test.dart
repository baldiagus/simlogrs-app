import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:simlog_mobile/core/models/pagination_meta.dart';
import 'package:simlog_mobile/features/notifikasi/data/repositories/notifikasi_repository.dart';
import 'package:simlog_mobile/features/notifikasi/presentation/screens/notifikasi_screen.dart';
import 'package:simlog_mobile/features/pengadaan/data/models/approval_item_model.dart';
import 'package:simlog_mobile/features/pengadaan/presentation/providers/approval_provider.dart';
import 'package:simlog_mobile/features/aset/data/models/pengalihan_model.dart';
import 'package:simlog_mobile/features/aset/presentation/providers/pengalihan_provider.dart';
import 'package:simlog_mobile/features/auth/data/models/user_model.dart';
import 'package:simlog_mobile/features/auth/presentation/providers/auth_provider.dart';
import 'package:simlog_mobile/features/dashboard/data/models/dashboard_summary_model.dart';
import 'package:simlog_mobile/features/dashboard/presentation/providers/dashboard_provider.dart';
import 'package:simlog_mobile/features/dashboard/presentation/screens/home_screen.dart';
import 'package:simlog_mobile/features/dashboard/presentation/views/dashboard_eksekutif_view.dart';
import 'package:simlog_mobile/features/dashboard/presentation/views/dashboard_gudang_view.dart';
import 'package:simlog_mobile/features/dashboard/presentation/views/dashboard_ipsrs_view.dart';
import 'package:simlog_mobile/features/dashboard/presentation/views/dashboard_ruangan_view.dart';
import 'package:simlog_mobile/features/distribusi/presentation/screens/amprah_hub_screen.dart';
import 'package:simlog_mobile/features/distribusi/presentation/providers/distribusi_provider.dart';
import 'package:simlog_mobile/features/distribusi/data/models/amprah_model.dart';
import 'package:simlog_mobile/features/distribusi/data/models/sppb_model.dart';
import 'package:simlog_mobile/features/maintenance/presentation/screens/lapor_rusak_hub_screen.dart';
import 'package:simlog_mobile/features/maintenance/presentation/providers/maintenance_provider.dart';
import 'package:simlog_mobile/features/maintenance/presentation/providers/tiket_maintenance_provider.dart';
import 'package:simlog_mobile/features/maintenance/data/models/tiket_maintenance_model.dart';
import 'package:simlog_mobile/features/maintenance/data/models/spk_header_model.dart';
import 'package:simlog_mobile/features/dashboard/presentation/widgets/dashboard_shortcut_layout.dart';
import 'package:simlog_mobile/features/dashboard/presentation/widgets/gudang_shortcut_grid.dart';
import 'package:simlog_mobile/features/dashboard/presentation/widgets/ipsrs_shortcut_grid.dart';
import 'package:simlog_mobile/features/pengadaan/presentation/screens/pengadaan_hub_screen.dart';
import 'package:simlog_mobile/features/pengadaan/presentation/providers/pengadaan_provider.dart';
import 'package:simlog_mobile/features/pengadaan/data/models/pr_model.dart';
import 'package:simlog_mobile/features/pengadaan/data/models/po_model.dart';
import 'package:simlog_mobile/features/gudang/presentation/providers/inbound_provider.dart';
import 'package:simlog_mobile/features/gudang/data/models/po_inbound_model.dart';
class MockAuthNotifier extends StateNotifier<AuthState> implements AuthNotifier {
  MockAuthNotifier(UserModel user) : super(AuthState.authenticated(user));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _InboxRepository extends Fake implements NotifikasiRepository {
  @override
  Future<NotifikasiPage> getDaftar({
    int page = 1,
    bool hanyaBelumDibaca = false,
  }) async => NotifikasiPage(halaman: PagedResponse.empty(), belumDibaca: 0);
}

void main() {
  const dummySummary = DashboardSummaryModel(
    hero: HeroMetricModel(
      judul: 'Agenda Operasional',
      total: 3,
      satuan: 'Item',
      labelTombol: 'Periksa',
      targetAksi: 'none',
      subMetrik: [],
    ),
    recentActivities: [],
  );

  const karuUser = UserModel(
    id: 1,
    name: 'Karu IGD',
    email: 'karu@simlogrs.local',
    roles: ['kepala_unit'],
    permissions: ['page_KepalaUnitDashboard'],
    unit: UnitModel(id: 3, nama: 'IGD', kode: 'IGD'),
  );

  const gudangUser = UserModel(
    id: 2,
    name: 'Petugas Gudang Sentral',
    email: 'gudang@simlogrs.local',
    roles: ['petugas_gudang'],
    permissions: ['page_GudangDashboard'],
    gudang: GudangModel(id: 1, nama: 'Gudang Sentral', kode: 'GUD_SENTRAL'),
  );

  const teknisiUser = UserModel(
    id: 3,
    name: 'Teknisi Elektro',
    email: 'teknisi@simlogrs.local',
    roles: ['teknisi'],
    permissions: ['page_TeknisiDashboard'],
    unit: UnitModel(id: 2, nama: 'IPSRS', kode: 'IPSRS'),
  );

  const manajemenUser = UserModel(
    id: 4,
    name: 'Direktur Keuangan',
    email: 'direksi@simlogrs.local',
    roles: ['manajemen'],
    permissions: ['page_ManajemenDashboard'],
    unit: UnitModel(id: 8, nama: 'Direksi', kode: 'DIREKSI'),
  );

  const superadminUser = UserModel(
    id: 99,
    name: 'Bambang Superadmin',
    email: 'superadmin@simlogrs.local',
    roles: ['super_admin'],
    permissions: [],
  );
  Widget createWidgetForUser(UserModel user) {
    return ProviderScope(
      overrides: [
        authStateProvider.overrideWith((ref) => MockAuthNotifier(user)),
        notifikasiRepositoryProvider.overrideWithValue(_InboxRepository()),
        dashboardSummaryProvider.overrideWith((ref) => Future.value(dummySummary)),
        approvalPendingProvider.overrideWith((ref) => Future.value(const ApprovalPendingResponse(prList: [], amprahList: [], totalPr: 0, totalAmprah: 0))),
        daftarPengalihanProvider('aktif').overrideWith((ref) => Future.value(<PengalihanItemModel>[])),
        daftarPengalihanProvider('riwayat').overrideWith((ref) => Future.value(<PengalihanItemModel>[])),
        daftarAmprahProvider.overrideWith((ref, params) => Future.value(<AmprahHeaderModel>[])),
        sppbInboundProvider.overrideWith((ref) => Future.value(<SppbHeaderModel>[])),
        spkListProvider.overrideWith((ref, status) => Future.value(<SpkHeaderModel>[])),
        daftarTiketUnitProvider.overrideWith((ref, params) => Future.value(<TiketMaintenanceModel>[])),
        daftarPrProvider.overrideWith((ref) => Future.value(<PrHeaderModel>[])),
        poListProvider.overrideWith((ref) => Future.value(<PesananPembelianModel>[])),
        daftarPoInboundProvider.overrideWith((ref) => Future.value(<PoInboundHeaderModel>[])),
      ],
      child: const MaterialApp(
        home: HomeScreen(),
      ),
    );
  }

  for (final user in [karuUser, gudangUser, teknisiUser, manajemenUser, superadminUser]) {
    testWidgets('${user.roles.first}: lonceng membuka inbox dari Beranda sebenarnya', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(createWidgetForUser(user));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Notifikasi'));
      await tester.pumpAndSettle();

      expect(find.byType(NotifikasiScreen), findsOneWidget);
      expect(find.text('Belum ada notifikasi'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.byTooltip('Notifikasi'), findsOneWidget);
    });
  }

  testWidgets('HomeScreen routes Karu user to DashboardRuanganView', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(createWidgetForUser(karuUser));
    await tester.pumpAndSettle();

    expect(find.byType(DashboardRuanganView), findsOneWidget);
    expect(find.text('Pengadaan'), findsOneWidget);
    expect(find.text('Pengalihan & Mutasi Aset'), findsOneWidget);
    expect(find.byType(DashboardGudangView), findsNothing);
    expect(find.byType(DashboardIpsrsView), findsNothing);
    expect(find.byType(DashboardEksekutifView), findsNothing);

    // Tap Amprah Ruangan button
    final amprahBtn = find.text('Amprah Ruangan');
    await tester.ensureVisible(amprahBtn);
    await tester.tap(amprahBtn);
    await tester.pumpAndSettle();
    expect(find.byType(AmprahHubScreen), findsOneWidget);

    // Go back
    Navigator.pop(tester.element(find.byType(AmprahHubScreen)));
    await tester.pumpAndSettle();

    // Tap Lapor Rusak button -> now opens LaporRusakHubScreen
    final laporBtn = find.text('Lapor Rusak');
    await tester.ensureVisible(laporBtn);
    await tester.tap(laporBtn);
    await tester.pumpAndSettle();
    expect(find.byType(LaporRusakHubScreen), findsOneWidget);

    // Go back
    Navigator.pop(tester.element(find.byType(LaporRusakHubScreen)));
    await tester.pumpAndSettle();

    // Tap Pengadaan button -> opens PengadaanHubScreen
    final pengadaanBtn = find.text('Pengadaan');
    await tester.ensureVisible(pengadaanBtn);
    await tester.tap(pengadaanBtn);
    await tester.pumpAndSettle();
    expect(find.byType(PengadaanHubScreen), findsOneWidget);
  });

  testWidgets('HomeScreen routes Gudang user to DashboardGudangView', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(createWidgetForUser(gudangUser));
    await tester.pumpAndSettle();

    expect(find.byType(DashboardGudangView), findsOneWidget);
    expect(find.text('Persediaan Stok Gudang'), findsOneWidget);
    expect(find.text('Tata Letak Rak'), findsNothing);
    expect(find.text('Daftar Rak Gudang'), findsNothing);
    expect(find.byType(DashboardRuanganView), findsNothing);
    expect(find.byType(DashboardIpsrsView), findsNothing);
    expect(find.byType(DashboardEksekutifView), findsNothing);
  });

  testWidgets('HomeScreen routes Teknisi user to DashboardIpsrsView', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(createWidgetForUser(teknisiUser));
    await tester.pumpAndSettle();
    expect(find.byType(DashboardIpsrsView), findsOneWidget);
    expect(find.byType(IpsrsShortcutGrid), findsOneWidget);
    expect(find.text('Tugas Lapangan Teknisi'), findsOneWidget);
    expect(find.text('Pengadaan'), findsNothing);
    expect(find.text('Amprah Ruangan'), findsNothing);
    expect(find.text('Sirkulasi Aset'), findsNothing);
    expect(find.text('Lapor Rusak'), findsNothing);
    expect(find.byType(DashboardRuanganView), findsNothing);
    expect(find.byType(DashboardGudangView), findsNothing);
    expect(find.byType(DashboardEksekutifView), findsNothing);
  });

  testWidgets('HomeScreen routes Superadmin user to DashboardEksekutifView with GudangShortcutGrid', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(createWidgetForUser(superadminUser));
    await tester.pumpAndSettle();

    expect(find.byType(DashboardEksekutifView), findsOneWidget);
    expect(find.byType(GudangShortcutGrid), findsOneWidget);
    expect(find.text('Monitoring FEFO'), findsOneWidget);
    expect(find.text('Buku Mutasi'), findsOneWidget);
    expect(find.text('Stock Opname'), findsOneWidget);
    expect(find.text('Otorisasi Selisih'), findsOneWidget);
    expect(find.text('Tata Letak Rak'), findsNothing);
    expect(find.text('Daftar Rak Gudang'), findsNothing);
  });

  testWidgets('HomeScreen routes Manajemen user to DashboardEksekutifView', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(createWidgetForUser(manajemenUser));
    await tester.pumpAndSettle();

    expect(find.byType(DashboardEksekutifView), findsOneWidget);
    expect(find.text('Pengalihan & Mutasi Aset'), findsOneWidget);
    expect(find.text('Pagu & Realisasi Anggaran RS'), findsNothing);
    expect(find.text('Pusat Audit Internal SPI & CAPA'), findsNothing);
    expect(find.byType(DashboardRuanganView), findsNothing);
    expect(find.byType(DashboardGudangView), findsNothing);
    expect(find.byType(DashboardIpsrsView), findsNothing);

    // Tap Amprah Ruangan button in executive dashboard
    final amprahBtn = find.text('Amprah Ruangan');
    await tester.ensureVisible(amprahBtn);
    await tester.tap(amprahBtn);
    await tester.pumpAndSettle();
    expect(find.byType(AmprahHubScreen), findsOneWidget);

    // Go back
    Navigator.pop(tester.element(find.byType(AmprahHubScreen)));
    await tester.pumpAndSettle();
    // Tap Lapor Rusak button in executive dashboard
    final laporBtn = find.text('Lapor Rusak');
    await tester.ensureVisible(laporBtn);
    await tester.tap(laporBtn);
    await tester.pumpAndSettle();
    expect(find.byType(LaporRusakHubScreen), findsOneWidget);
  });

  for (final user in [karuUser, gudangUser, teknisiUser, manajemenUser, superadminUser]) {
    testWidgets('${user.roles.first}: semua DashboardShortcutCard di beranda punya lebar konsisten dan tinggi sama per baris',
        (tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(createWidgetForUser(user));
      await tester.pumpAndSettle();

      final cardFinder = find.byType(DashboardShortcutCard);
      expect(cardFinder, findsAtLeastNWidgets(2));

      final rects = <Rect>[];
      for (var i = 0; i < tester.widgetList(cardFinder).length; i++) {
        rects.add(tester.getRect(cardFinder.at(i)));
      }

      // Semua kartu pintasan di beranda harus punya lebar yang sama persis
      final expectedWidth = rects.first.width;
      for (final rect in rects) {
        expect(rect.width, closeTo(expectedWidth, 0.5));
      }

      // Kartu pada baris yang sama (top sama) harus punya tinggi yang sama persis
      for (var i = 0; i < rects.length; i++) {
        for (var j = i + 1; j < rects.length; j++) {
          if ((rects[i].top - rects[j].top).abs() < 1.0) {
            expect(rects[i].height, closeTo(rects[j].height, 0.5));
          }
        }
      }
    });
  }
}
