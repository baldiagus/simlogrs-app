import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:simlog_mobile/features/gudang/data/models/stock_opname_model.dart';
import 'package:simlog_mobile/features/gudang/presentation/screens/hitung_fisik_opname_screen.dart';

void main() {
  final sampleOpname = StokOpnameSesiModel(
    id: 1,
    kode: 'OPN-202610-001',
    gudangId: 1,
    gudangNama: 'Gudang Sentral Logistik Non-Medis',
    tanggalOpname: '2026-10-02',
    status: 'BERJALAN',
    catatan: '',
    petugasInisiasi: 'Hendra Kusuma, S.T.',
    totalItem: 2,
    totalTerhitung: 0,
    totalSelisih: 0,
    details: [
      StokOpnameDetailItemModel(
        id: 10,
        stokBatchId: 100,
        barangId: 1,
        namaBarang: 'Masker Bedah 3-Ply Earloop OneMed',
        kodeBarang: 'BRG-001',
        satuan: 'Box',
        nomorBatch: 'BATCH-OM-2605A',
        lokasiRak: 'Rak B3 - Masker Bedah & APD Perawat',
        jumlahSistem: 40,
        jumlahFisik: 0,
        selisih: -40,
      ),
      StokOpnameDetailItemModel(
        id: 11,
        stokBatchId: 101,
        barangId: 2,
        namaBarang: 'Sprei Bed Pasien Polos Katun Putih Bersih',
        kodeBarang: 'BRG-002',
        satuan: 'Pcs',
        nomorBatch: 'BATCH-LIN-2606',
        lokasiRak: 'B1 - Linen Medis & Sprei Pasien',
        jumlahSistem: 18,
        jumlahFisik: null,
        selisih: 0,
      ),
    ],
  );

  for (final size in [const Size(360, 800), const Size(402, 817), const Size(1280, 800)]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('HitungFisikOpnameScreen renders tidy layout without overflow at $size scale $scale',
          (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
                child: child!,
              ),
              home: HitungFisikOpnameScreen(opname: sampleOpname),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('BATCH-OM-2605A'), findsOneWidget);
        expect(find.text('Masker Bedah 3-Ply Earloop OneMed'), findsOneWidget);
        // Tidak menduplikasi prefiks "Rak: Rak ..."
        expect(find.text('Rak B3 - Masker Bedah & APD Perawat'), findsOneWidget);
        expect(find.textContaining('Rak: Rak'), findsNothing);

        if (scale == 1.0) {
          final bukuRect = tester.getRect(find.text('Stok Buku').first);
          final fisikRect = tester.getRect(find.text('Fisik Riil (Box)'));
          expect(bukuRect.top, closeTo(fisikRect.top, 2.0));
          expect(fisikRect.left, greaterThan(bukuRect.left));
        }

        await tester.scrollUntilVisible(
          find.text('Rak: B1 - Linen Medis & Sprei Pasien'),
          250,
          scrollable: find.descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          ).first,
        );
        expect(find.text('Rak: B1 - Linen Medis & Sprei Pasien'), findsOneWidget);

        expect(tester.takeException(), isNull);
      });
    }
  }
}
