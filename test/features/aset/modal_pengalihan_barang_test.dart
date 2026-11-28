import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:simlog_mobile/features/aset/presentation/providers/pengalihan_provider.dart';
import 'package:simlog_mobile/features/aset/presentation/widgets/modal_pengalihan_barang_sheet.dart';
import 'package:simlog_mobile/features/auth/data/models/user_model.dart';
import 'package:simlog_mobile/features/auth/presentation/providers/auth_provider.dart';
import 'package:simlog_mobile/features/master/data/models/master_barang_item_model.dart';
import 'package:simlog_mobile/features/master/presentation/providers/master_barang_provider.dart';

class MockAuthNotifier extends StateNotifier<AuthState> implements AuthNotifier {
  MockAuthNotifier(UserModel user) : super(AuthState.authenticated(user));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakePengalihanActionNotifier extends StateNotifier<PengalihanActionState>
    implements PengalihanActionNotifier {
  FakePengalihanActionNotifier() : super(const PengalihanActionState());

  bool ajukanBarangCalled = false;

  @override
  Future<bool> ajukanPengalihanBarang(Map<String, dynamic> payload) async {
    ajukanBarangCalled = true;
    return true;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  const testGudangUser = UserModel(
    id: 3,
    name: 'Hendra Kusuma, S.T.',
    email: 'kepalagudang@simlogrs.local',
    roles: ['kepala_gudang'],
    permissions: [],
    gudang: GudangModel(id: 1, nama: 'Gudang Sentral Logistik Non-Medis', kode: 'GUD_SENTRAL'),
  );

  final dummyBarangs = [
    const MasterBarangItemModel(
      id: 2,
      kode: 'BRG-2026-002',
      nama: 'Kertas A4',
      tipe: 'HABIS_PAKAI',
      tipeLabel: 'Habis Pakai',
      kategori: 'ATK',
      satuan: 'Rim',
      simbolSatuan: 'Rim',
      merek: 'PaperOne',
      pemasok: 'PT Supplier',
      hargaBeliTerakhir: 50000,
      hargaEstimasi: 50000,
      stokMinimum: 5,
      stokMaksimum: 100,
      titikPesan: 10,
      status: 'AKTIF',
      stokGudang: 42,
      stokRuangan: 0,
      totalAset: 0,
    ),
  ];

  final dummyGudangs = [
    const GudangModel(id: 1, nama: 'Gudang Sentral Logistik Non-Medis', kode: 'GUD_SENTRAL'),
    const GudangModel(id: 2, nama: 'Gudang Suku Cadang IPSRS', kode: 'GUD_IPSRS'),
    const GudangModel(id: 3, nama: 'Gudang ATK & Cetakan', kode: 'GUD_ATK'),
  ];

  testWidgets('ModalPengalihanBarangSheet renders form, locks destination, and submits transfer', (tester) async {
    tester.view.physicalSize = const Size(400, 1000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final fakeNotifier = FakePengalihanActionNotifier();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authStateProvider.overrideWith((ref) => MockAuthNotifier(testGudangUser)),
          masterBarangListProvider.overrideWith((ref) => Future.value(dummyBarangs)),
          masterGudangListProvider.overrideWith((ref) => Future.value(dummyGudangs)),
          stokTersediaGudangProvider((barangId: 2, gudangId: 2)).overrideWith((ref) => Future.value(0)),
          stokTersediaGudangProvider((barangId: 2, gudangId: 3)).overrideWith((ref) => Future.value(26)),
          pengalihanActionProvider.overrideWith((ref) => fakeNotifier),
        ],
        child: const MaterialApp(
          home: Scaffold(
            body: ModalPengalihanBarangSheet(),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // Verify Tahap 1 and Tahap 2 card headers
    expect(find.text('Tahap 1: Komoditas & Fasilitas Asal'), findsOneWidget);
    expect(find.text('Tahap 2: Kuantitas & Alasan'), findsOneWidget);

    // Verify locked destination warehouse is displayed
    expect(find.text('Gudang Sentral Logistik Non-Medis'), findsWidgets);

    // Verify submit button exists
    final submitBtn = find.text('Ajukan Pengalihan Barang');
    expect(submitBtn, findsOneWidget);

    // Before barang is picked, warehouse dropdown is disabled with hint
    final dropdownFinder = find.byKey(const Key('dropdown_gudang_asal_barang'));
    expect(dropdownFinder, findsOneWidget);
    expect(find.text('Pilih komoditas barang terlebih dahulu'), findsOneWidget);

    // Fill reason
    await tester.enterText(
      find.byKey(const Key('field_alasan_barang')),
      'Kebutuhan mendesak restok kertas di gudang sentral',
    );
    await tester.pumpAndSettle();

    // Select barang from dropdown
    final barangDropdown = find.byKey(const Key('dropdown_barang_logistik'));
    expect(barangDropdown, findsOneWidget);
    await tester.tap(barangDropdown);
    await tester.pumpAndSettle();
    final optionKertas = find.textContaining('Kertas A4').last;
    await tester.tap(optionKertas);
    await tester.pumpAndSettle();

    // Now warehouse dropdown is enabled and filtered to only warehouses with stock > 0
    await tester.tap(dropdownFinder);
    await tester.pumpAndSettle();

    // Gudang ATK (stock 26) is available, while Gudang IPSRS (stock 0) is filtered out
    expect(find.text('Gudang ATK & Cetakan'), findsWidgets);
    expect(find.text('Gudang Suku Cadang IPSRS'), findsNothing);

    // Tap Gudang ATK
    final optionGudangAtk = find.text('Gudang ATK & Cetakan').last;
    await tester.tap(optionGudangAtk);
    await tester.pumpAndSettle();

    // Verify stock availability text appears
    expect(find.textContaining('Stok tersedia di gudang asal: 26 unit'), findsOneWidget);

    // Verify stepper exists and increase quantity using + button
    final stepperFinder = find.byKey(const Key('stepper_jumlah_barang'));
    expect(stepperFinder, findsOneWidget);
    final plusBtn = find.descendant(of: stepperFinder, matching: find.byIcon(LucideIcons.plus));
    await tester.tap(plusBtn);
    await tester.pumpAndSettle();
    await tester.tap(plusBtn);
    await tester.pumpAndSettle();
    expect(find.text('3'), findsOneWidget);

    // Tap submit
    await tester.ensureVisible(submitBtn);
    await tester.tap(submitBtn);
    await tester.pumpAndSettle();

    expect(fakeNotifier.ajukanBarangCalled, isTrue);
    await tester.pump(const Duration(seconds: 4));
  });

  testWidgets('ModalPengalihanBarangSheet clamps quantity when exceeding available stock', (tester) async {
    tester.view.physicalSize = const Size(400, 1000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final fakeNotifier = FakePengalihanActionNotifier();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authStateProvider.overrideWith((ref) => MockAuthNotifier(testGudangUser)),
          masterBarangListProvider.overrideWith((ref) => Future.value(dummyBarangs)),
          masterGudangListProvider.overrideWith((ref) => Future.value(dummyGudangs)),
          stokTersediaGudangProvider((barangId: 2, gudangId: 3)).overrideWith((ref) => Future.value(10)),
          pengalihanActionProvider.overrideWith((ref) => fakeNotifier),
        ],
        child: const MaterialApp(
          home: Scaffold(
            body: ModalPengalihanBarangSheet(),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // Select barang first
    await tester.tap(find.byKey(const Key('dropdown_barang_logistik')));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Kertas A4').last);
    await tester.pumpAndSettle();

    // Select origin warehouse
    await tester.tap(find.byKey(const Key('dropdown_gudang_asal_barang')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Gudang ATK & Cetakan').last);
    await tester.pumpAndSettle();

    // Enter quantity 25 via stepper text field (exceeding stock of 10)
    final stepperField = find.descendant(of: find.byKey(const Key('stepper_jumlah_barang')), matching: find.byType(TextField));
    expect(stepperField, findsOneWidget);
    await tester.enterText(stepperField, '25');
    await tester.pumpAndSettle();

    // Should be clamped to max 10
    expect(find.text('10'), findsOneWidget);
    await tester.pump(const Duration(seconds: 4));
  });

  testWidgets('ModalPengalihanBarangSheet resets origin warehouse when changing to barang with no stock', (tester) async {
    tester.view.physicalSize = const Size(400, 1000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    const secondBarang = MasterBarangItemModel(
      id: 5,
      kode: 'BRG-2026-005',
      nama: 'Tinta Printer Epson',
      tipe: 'HABIS_PAKAI',
      tipeLabel: 'Habis Pakai',
      kategori: 'ATK',
      satuan: 'Botol',
      simbolSatuan: 'Btl',
      merek: 'Epson',
      pemasok: 'PT Supplier',
      hargaBeliTerakhir: 75000,
      hargaEstimasi: 75000,
      stokMinimum: 2,
      stokMaksimum: 20,
      titikPesan: 5,
      status: 'AKTIF',
      stokGudang: 5,
      stokRuangan: 0,
      totalAset: 0,
    );

    final fakeNotifier = FakePengalihanActionNotifier();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authStateProvider.overrideWith((ref) => MockAuthNotifier(testGudangUser)),
          masterBarangListProvider.overrideWith((ref) => Future.value([...dummyBarangs, secondBarang])),
          masterGudangListProvider.overrideWith((ref) => Future.value(dummyGudangs)),
          stokTersediaGudangProvider((barangId: 2, gudangId: 3)).overrideWith((ref) => Future.value(15)),
          stokTersediaGudangProvider((barangId: 5, gudangId: 3)).overrideWith((ref) => Future.value(0)),
          stokTersediaGudangProvider((barangId: 5, gudangId: 2)).overrideWith((ref) => Future.value(5)),
          pengalihanActionProvider.overrideWith((ref) => fakeNotifier),
        ],
        child: const MaterialApp(
          home: Scaffold(
            body: ModalPengalihanBarangSheet(),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // Select Kertas A4
    await tester.tap(find.byKey(const Key('dropdown_barang_logistik')));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Kertas A4').last);
    await tester.pumpAndSettle();

    // Select Gudang ATK
    await tester.tap(find.byKey(const Key('dropdown_gudang_asal_barang')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Gudang ATK & Cetakan').last);
    await tester.pumpAndSettle();

    expect(find.textContaining('Stok tersedia di gudang asal: 15 unit'), findsOneWidget);

    // Switch barang to Tinta Printer Epson (which has 0 stock in Gudang ATK)
    await tester.tap(find.byKey(const Key('dropdown_barang_logistik')));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Tinta Printer Epson').last);
    await tester.pumpAndSettle();

    // Origin warehouse selection should have been reset (no longer showing stock for Gudang ATK)
    expect(find.textContaining('Stok tersedia di gudang asal: 15 unit'), findsNothing);
  });

  testWidgets('ModalPengalihanBarangSheet supports searching komoditas barang inside picker sheet', (tester) async {
    tester.view.physicalSize = const Size(400, 1000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    const secondBarang = MasterBarangItemModel(
      id: 5,
      kode: 'BRG-2026-005',
      nama: 'Tinta Printer Epson EcoTank Hitam 003',
      tipe: 'HABIS_PAKAI',
      tipeLabel: 'Habis Pakai',
      kategori: 'ATK',
      satuan: 'Botol',
      simbolSatuan: 'Btl',
      merek: 'Epson',
      pemasok: 'PT Supplier',
      hargaBeliTerakhir: 75000,
      hargaEstimasi: 75000,
      stokMinimum: 2,
      stokMaksimum: 20,
      titikPesan: 5,
      status: 'AKTIF',
      stokGudang: 5,
      stokRuangan: 0,
      totalAset: 0,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authStateProvider.overrideWith((ref) => MockAuthNotifier(testGudangUser)),
          masterBarangListProvider.overrideWith((ref) => Future.value([...dummyBarangs, secondBarang])),
          masterGudangListProvider.overrideWith((ref) => Future.value(dummyGudangs)),
          stokTersediaGudangProvider((barangId: 5, gudangId: 2)).overrideWith((ref) => Future.value(5)),
          stokTersediaGudangProvider((barangId: 5, gudangId: 3)).overrideWith((ref) => Future.value(0)),
          pengalihanActionProvider.overrideWith((ref) => FakePengalihanActionNotifier()),
        ],
        child: const MaterialApp(
          home: Scaffold(
            body: ModalPengalihanBarangSheet(),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('dropdown_barang_logistik')));
    await tester.pumpAndSettle();

    expect(find.text('Kertas A4'), findsOneWidget);
    expect(find.text('Tinta Printer Epson EcoTank Hitam 003'), findsOneWidget);

    // Search by kode or name
    final searchField = find.byType(TextField).last;
    await tester.enterText(searchField, 'BRG-2026-005');
    await tester.pumpAndSettle();

    expect(find.text('Tinta Printer Epson EcoTank Hitam 003'), findsOneWidget);
    expect(find.text('Kertas A4'), findsNothing);

    await tester.tap(find.text('Tinta Printer Epson EcoTank Hitam 003'));
    await tester.pumpAndSettle();

    expect(find.text('Tinta Printer Epson EcoTank Hitam 003'), findsOneWidget);
  });
}
