import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:simlog_mobile/core/network/api_response.dart';
import 'package:simlog_mobile/features/maintenance/data/models/rekam_medis_aset_model.dart';
import 'package:simlog_mobile/features/maintenance/data/models/teknisi_option_model.dart';
import 'package:simlog_mobile/features/maintenance/data/repositories/ipsrs_repository.dart';
import 'package:simlog_mobile/features/maintenance/presentation/providers/ipsrs_providers.dart';
import 'package:simlog_mobile/features/maintenance/presentation/providers/tiket_maintenance_provider.dart';
import 'package:simlog_mobile/features/maintenance/presentation/widgets/form_tambah_jadwal_sheet.dart';

/// Repository IPSRS palsu untuk mencatat argumen simpanJadwalPreventif.
class _FakeIpsrsRepository extends Fake implements IpsrsRepository {
  Map<String, dynamic>? lastPayload;

  @override
  Future<Map<String, dynamic>> simpanJadwalPreventif({
    required int asetId,
    required String jenisMaintenance,
    required int intervalNilai,
    required String intervalTipe,
    required String tanggalBerikutnya,
    int? teknisiId,
    String? catatan,
  }) async {
    lastPayload = {
      'aset_id': asetId,
      'jenis_maintenance': jenisMaintenance,
      'interval_nilai': intervalNilai,
      'interval_tipe': intervalTipe,
      'tanggal_berikutnya': tanggalBerikutnya,
      'teknisi_id': teknisiId,
      'catatan': catatan,
    };
    return {'id': 99, 'kode': 'JPV-099'};
  }
}

void main() {
  const sampleAset = [
    RekamMedisAsetKatalogModel(
      id: 10,
      kodeAset: 'AST-010',
      nomorSeri: 'SN-10',
      namaSarana: 'Ventilator ICU',
      kategori: 'Alat Medis',
      merek: 'Mindray',
      kondisi: 'BAIK',
      status: 'TERSEDIA',
      lokasi: 'Ruang ICU',
      totalServis: 1,
    ),
  ];

  const sampleTeknisi = [
    TeknisiOptionModel(
      id: 7,
      nama: 'Budi Santoso',
      email: 'budi.teknisi@simlogrs.local',
      nip: '19880101',
    ),
    TeknisiOptionModel(
      id: 8,
      nama: 'Agus Priyono',
      email: 'agus.teknisi@simlogrs.local',
      nip: '19900202',
    ),
  ];

  Future<void> pumpSheet(
    WidgetTester tester, {
    required _FakeIpsrsRepository fakeRepo,
    Future<List<TeknisiOptionModel>> Function()? teknisiLoader,
  }) async {
    tester.view.physicalSize = const Size(430, 1000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ipsrsRepositoryProvider.overrideWithValue(fakeRepo),
          rekamMedisKatalogProvider.overrideWith((ref) async => sampleAset),
          teknisiListProvider.overrideWith(
            (ref) => teknisiLoader != null ? teknisiLoader() : Future.value(sampleTeknisi),
          ),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => FormTambahJadwalSheet.show(context),
                child: const Text('Buka Form'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Buka Form'));
    await tester.pumpAndSettle();
  }

  testWidgets('menampilkan input Penanggung Jawab Teknisi wajib dan mengirim teknisiId terpilih saat simpan',
      (tester) async {
    final fakeRepo = _FakeIpsrsRepository();
    await pumpSheet(tester, fakeRepo: fakeRepo);

    expect(find.text('Penanggung Jawab Teknisi *'), findsOneWidget);

    // 1. Pilih sarana / aset
    await tester.tap(find.text('Pilih aset rumah sakit...'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ventilator ICU'));
    await tester.pumpAndSettle();

    // 2. Pilih penanggung jawab teknisi
    await tester.ensureVisible(find.text('Pilih penanggung jawab teknisi...'));
    await tester.tap(find.text('Pilih penanggung jawab teknisi...'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Agus Priyono (agus.teknisi@simlogrs.local)').last);
    await tester.pumpAndSettle();

    // 3. Simpan
    await tester.ensureVisible(find.text('Simpan Jadwal Preventif'));
    await tester.tap(find.text('Simpan Jadwal Preventif'));
    await tester.pumpAndSettle();

    expect(fakeRepo.lastPayload, isNotNull);
    expect(fakeRepo.lastPayload!['aset_id'], 10);
    expect(fakeRepo.lastPayload!['teknisi_id'], 8);

    // Selesaikan timer auto-dismiss AppToast
    await tester.pump(const Duration(seconds: 4));
  });

  testWidgets('menolak simpan bila penanggung jawab teknisi belum dipilih', (tester) async {
    final fakeRepo = _FakeIpsrsRepository();
    await pumpSheet(tester, fakeRepo: fakeRepo);

    await tester.tap(find.text('Pilih aset rumah sakit...'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ventilator ICU'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Simpan Jadwal Preventif'));
    await tester.tap(find.text('Simpan Jadwal Preventif'));
    await tester.pumpAndSettle();

    expect(find.text('Penanggung jawab teknisi wajib dipilih'), findsOneWidget);
    expect(fakeRepo.lastPayload, isNull);
  });

  testWidgets('menampilkan pesan error ramah bila daftar teknisi gagal dimuat dan mencegah simpan',
      (tester) async {
    final fakeRepo = _FakeIpsrsRepository();
    await pumpSheet(
      tester,
      fakeRepo: fakeRepo,
      teknisiLoader: () => Future.error(ApiException(message: 'Internal error')),
    );

    expect(find.text('Penanggung Jawab Teknisi *'), findsOneWidget);
    expect(
      find.text('Terjadi kendala saat memuat daftar teknisi. Silakan coba lagi.'),
      findsOneWidget,
    );

    await tester.tap(find.text('Pilih aset rumah sakit...'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ventilator ICU'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Simpan Jadwal Preventif'));
    await tester.tap(find.text('Simpan Jadwal Preventif'));
    await tester.pumpAndSettle();

    expect(fakeRepo.lastPayload, isNull);
    await tester.pump(const Duration(seconds: 4));
  });
}
