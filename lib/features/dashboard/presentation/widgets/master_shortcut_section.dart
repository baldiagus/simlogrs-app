import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../master/presentation/screens/master_barang_screen.dart';
import '../../../master/presentation/screens/register_aset_screen.dart';
import 'dashboard_shortcut_layout.dart';

class MasterShortcutSection extends StatelessWidget {
  const MasterShortcutSection({super.key});

  /// Membangun pintasan master dengan kolom sesuai ruang dan pembesaran teks.
  @override
  Widget build(BuildContext context) {
    return DashboardShortcutLayout(
      children: [
        DashboardShortcutCard(
          title: 'Master Barang',
          subtitle: 'Katalog BHP & stok',
          icon: LucideIcons.package,
          iconColor: AppColors.tintBlue,
          bgColor: AppColors.tintBlueBg,
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const MasterBarangScreen()),
          ),
        ),
        DashboardShortcutCard(
          title: 'Register Aset',
          subtitle: 'Inventaris fisik RS',
          icon: LucideIcons.qrCode,
          iconColor: AppColors.tintOrange,
          bgColor: AppColors.tintOrangeBg,
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const RegisterAsetScreen()),
          ),
        ),
      ],
    );
  }
}
