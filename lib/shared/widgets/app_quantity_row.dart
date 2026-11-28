import 'package:flutter/material.dart';

/// Informasi di kiri dan kontrol jumlah ringkas di kanan, turun saat ruang sempit.
class AppQuantityRow extends StatelessWidget {
  const AppQuantityRow({super.key, required this.information, required this.control});

  final Widget information;
  final Widget control;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
      if (constraints.maxWidth < 280 * scale) {
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          information,
          const SizedBox(height: 8),
          Align(alignment: Alignment.centerRight, child: control),
        ]);
      }
      return Row(children: [
        Expanded(child: information),
        const SizedBox(width: 12),
        control,
      ]);
    },
  );
}
