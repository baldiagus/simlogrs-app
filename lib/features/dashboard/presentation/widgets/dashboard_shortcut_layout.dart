import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';

/// Menyusun kartu pintasan beranda secara konsisten: 2 kolom sama tinggi di ponsel standar
/// dan 1 kolom penuh saat ruang sempit atau teks diperbesar.
class DashboardShortcutLayout extends StatelessWidget {
  const DashboardShortcutLayout({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    if (children.isEmpty) return const SizedBox.shrink();

    return LayoutBuilder(
      builder: (context, constraints) {
        final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
        // Reserve card padding plus readable text space, not a viewport cutoff.
        final minimumCardWidth = 32 + 112 * textScale;
        const spacing = 12.0;
        final columns = constraints.maxWidth >= minimumCardWidth * 2 + spacing
            ? 2
            : 1;

        if (columns == 1) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < children.length; i++) ...[
                if (i > 0) const SizedBox(height: spacing),
                children[i],
              ],
            ],
          );
        }

        final rowCount = (children.length / 2).ceil();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var r = 0; r < rowCount; r++) ...[
              if (r > 0) const SizedBox(height: spacing),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: children[r * 2]),
                    const SizedBox(width: spacing),
                    Expanded(
                      child: r * 2 + 1 < children.length
                          ? children[r * 2 + 1]
                          : const SizedBox.shrink(),
                    ),
                  ],
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

/// Kartu pintasan beranda seragam untuk seluruh peran (Master, Aksi Cepat, Gudang, dan IPSRS).
class DashboardShortcutCard extends StatefulWidget {
  const DashboardShortcutCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.iconColor,
    required this.bgColor,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color iconColor;
  final Color bgColor;
  final VoidCallback onTap;

  @override
  State<DashboardShortcutCard> createState() => _DashboardShortcutCardState();
}

class _DashboardShortcutCardState extends State<DashboardShortcutCard> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
    // Tinggi minimum seragam (padding + ikon + 1 baris judul + 2 baris subjudul)
    // agar seluruh seksi beranda punya proporsi kartu yang sama.
    final minHeight = 76 + 56 * textScale;

    return AnimatedScale(
      scale: _isPressed ? 0.97 : 1.0,
      duration: const Duration(milliseconds: 140),
      curve: Curves.easeOutCubic,
      child: InkWell(
        onTap: widget.onTap,
        onTapDown: (_) => setState(() => _isPressed = true),
        onTapUp: (_) => setState(() => _isPressed = false),
        onTapCancel: () => setState(() => _isPressed = false),
        borderRadius: BorderRadius.circular(18),
        child: Container(
          constraints: BoxConstraints(minHeight: minHeight),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.border),
            boxShadow: const [
              BoxShadow(
                color: Color.fromRGBO(15, 23, 42, 0.03),
                blurRadius: 10,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.start,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: widget.bgColor,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(
                  widget.icon,
                  color: widget.iconColor,
                  size: 18,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                widget.title,
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: 3),
              Text(
                widget.subtitle,
                style: Theme.of(context)
                    .textTheme
                    .bodySmall
                    ?.copyWith(color: AppColors.textSecondary),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
