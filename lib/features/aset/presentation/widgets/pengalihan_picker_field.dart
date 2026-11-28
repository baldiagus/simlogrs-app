import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/app_search_bar.dart';

/// Satu opsi yang ditampilkan pada pemilih bottom sheet pengalihan.
class PengalihanPickerOption<T> {
  final T value;
  final String title;
  final String? subtitle;
  final String? badge;
  final String searchText;

  /// Membuat opsi pemilih dengan teks utama, subjudul opsional, badge, dan kata kunci pencarian.
  const PengalihanPickerOption({
    required this.value,
    required this.title,
    this.subtitle,
    this.badge,
    required this.searchText,
  });
}

/// Field pemilih berbasis bottom sheet yang rapi untuk teks panjang dan mendukung pencarian opsional.
class PengalihanPickerField<T> extends StatelessWidget {
  final Key? fieldKey;
  final String label;
  final String sheetTitle;
  final String placeholder;
  final IconData icon;
  final Color accentColor;
  final T? value;
  final List<PengalihanPickerOption<T>> options;
  final bool enabled;
  final bool searchable;
  final String searchHint;
  final String emptySearchText;
  final String? requiredMessage;
  final ValueChanged<T>? onChanged;

  /// Membuat field pemilih pengalihan yang tidak memotong teks multi-baris saat nilai terpilih.
  const PengalihanPickerField({
    super.key,
    this.fieldKey,
    required this.label,
    required this.sheetTitle,
    required this.placeholder,
    required this.icon,
    this.accentColor = AppColors.primaryPurple,
    required this.value,
    required this.options,
    this.enabled = true,
    this.searchable = false,
    this.searchHint = 'Cari...',
    this.emptySearchText = 'Tidak ada pilihan yang sesuai.',
    this.requiredMessage,
    this.onChanged,
  });

  /// Membuka modal bottom sheet berisi daftar pilihan (dan kolom cari bila [searchable] aktif).
  Future<T?> _openPickerSheet(BuildContext context) {
    final showSearch = searchable || options.length > 6;
    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        var query = '';
        return StatefulBuilder(
          builder: (context, update) {
            final filtered = query.isEmpty
                ? options
                : options
                    .where((o) => o.searchText.toLowerCase().contains(query))
                    .toList();

            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.viewInsetsOf(context).bottom,
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.sizeOf(context).height * 0.78,
                  minHeight: showSearch ? 340 : 200,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const SizedBox(height: 10),
                    Container(
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.border,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 12, 8, 8),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  sheetTitle,
                                  style: Theme.of(context).textTheme.titleMedium,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${filtered.length} pilihan tersedia',
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.copyWith(color: AppColors.textSecondary),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'Tutup',
                            onPressed: () => Navigator.pop(sheetContext),
                            icon: const Icon(Icons.close),
                          ),
                        ],
                      ),
                    ),
                    if (showSearch) ...[
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: AppSearchBar(
                          hint: searchHint,
                          debounce: Duration.zero,
                          onChanged: (val) =>
                              update(() => query = val.trim().toLowerCase()),
                          onClear: () => update(() => query = ''),
                        ),
                      ),
                      const SizedBox(height: 10),
                    ],
                    const Divider(height: 1, color: AppColors.border),
                    Flexible(
                      child: filtered.isEmpty
                          ? Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 24,
                                vertical: 40,
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    LucideIcons.searchX,
                                    size: 32,
                                    color: AppColors.textMuted,
                                  ),
                                  const SizedBox(height: 10),
                                  Text(
                                    emptySearchText,
                                    textAlign: TextAlign.center,
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodyMedium
                                        ?.copyWith(color: AppColors.textSecondary),
                                  ),
                                ],
                              ),
                            )
                          : ListView.separated(
                              shrinkWrap: true,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              itemCount: filtered.length,
                              separatorBuilder: (_, __) =>
                                  const Divider(height: 1, color: AppColors.border),
                              itemBuilder: (context, index) {
                                final option = filtered[index];
                                final isSelected = option.value == value;
                                return Material(
                                  color: isSelected
                                      ? accentColor.withValues(alpha: 0.08)
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(12),
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(12),
                                    onTap: () =>
                                        Navigator.pop(sheetContext, option.value),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 12,
                                      ),
                                      child: Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.center,
                                        children: [
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  option.title,
                                                  style: Theme.of(context)
                                                      .textTheme
                                                      .titleSmall
                                                      ?.copyWith(
                                                        color: isSelected
                                                            ? accentColor
                                                            : AppColors.textPrimary,
                                                        fontWeight: isSelected
                                                            ? FontWeight.w700
                                                            : FontWeight.w600,
                                                      ),
                                                ),
                                                if (option.subtitle != null &&
                                                    option.subtitle!
                                                        .isNotEmpty) ...[
                                                  const SizedBox(height: 3),
                                                  Text(
                                                    option.subtitle!,
                                                    style: Theme.of(context)
                                                        .textTheme
                                                        .bodySmall
                                                        ?.copyWith(
                                                          color: AppColors
                                                              .textSecondary,
                                                        ),
                                                  ),
                                                ],
                                              ],
                                            ),
                                          ),
                                          if (option.badge != null &&
                                              option.badge!.isNotEmpty) ...[
                                            const SizedBox(width: 8),
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 8,
                                                vertical: 4,
                                              ),
                                              decoration: BoxDecoration(
                                                color: accentColor.withValues(
                                                    alpha: 0.1),
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                              ),
                                              child: Text(
                                                option.badge!,
                                                style: Theme.of(context)
                                                    .textTheme
                                                    .labelSmall
                                                    ?.copyWith(
                                                      color: accentColor,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                    ),
                                              ),
                                            ),
                                          ],
                                          if (isSelected) ...[
                                            const SizedBox(width: 8),
                                            Icon(
                                              Icons.check_circle,
                                              size: 20,
                                              color: accentColor,
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  /// Membangun label field, kotak pemilih multi-baris yang rapi, serta teks error validasi.
  @override
  Widget build(BuildContext context) {
    final selectedOption =
        options.where((o) => o.value == value).firstOrNull;
    final canTap = enabled && onChanged != null && options.isNotEmpty;

    return FormField<T>(
      initialValue: value,
      validator: (_) =>
          value == null ? requiredMessage : null,
      builder: (field) {
        final hasError = field.errorText != null;
        final borderColor = hasError
            ? AppColors.danger
            : (selectedOption != null
                ? accentColor.withValues(alpha: 0.45)
                : AppColors.border);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: enabled
                        ? AppColors.textPrimary
                        : AppColors.textSecondary,
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 6),
            Material(
              color: enabled ? AppColors.surface : AppColors.surfaceSecondary,
              borderRadius: BorderRadius.circular(12),
              child: InkWell(
                key: fieldKey,
                borderRadius: BorderRadius.circular(12),
                onTap: canTap
                    ? () async {
                        final picked = await _openPickerSheet(context);
                        if (picked == null) return;
                        field.didChange(picked);
                        onChanged?.call(picked);
                      }
                    : null,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: borderColor,
                      width: selectedOption != null && !hasError ? 1.2 : 1,
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Icon(
                        icon,
                        size: 18,
                        color: selectedOption != null
                            ? accentColor
                            : (enabled
                                ? AppColors.textSecondary
                                : AppColors.textMuted),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: selectedOption == null
                            ? Text(
                                placeholder,
                                style: Theme.of(context)
                                    .textTheme
                                    .bodyMedium
                                    ?.copyWith(
                                      color: enabled
                                          ? AppColors.textMuted
                                          : AppColors.textSecondary,
                                    ),
                              )
                            : Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    selectedOption.title,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleSmall
                                        ?.copyWith(
                                          color: AppColors.textPrimary,
                                          fontWeight: FontWeight.w600,
                                        ),
                                  ),
                                  if (selectedOption.subtitle != null &&
                                      selectedOption.subtitle!.isNotEmpty) ...[
                                    const SizedBox(height: 2),
                                    Text(
                                      selectedOption.subtitle!,
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall
                                          ?.copyWith(
                                            color: AppColors.textSecondary,
                                          ),
                                    ),
                                  ],
                                ],
                              ),
                      ),
                      if (selectedOption?.badge != null &&
                          selectedOption!.badge!.isNotEmpty) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: accentColor.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            selectedOption.badge!,
                            style: Theme.of(context)
                                .textTheme
                                .labelSmall
                                ?.copyWith(
                                  color: accentColor,
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                        ),
                      ],
                      const SizedBox(width: 4),
                      Icon(
                        Icons.expand_more,
                        size: 20,
                        color: enabled
                            ? AppColors.textSecondary
                            : AppColors.textMuted,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (hasError) ...[
              const SizedBox(height: 5),
              Padding(
                padding: const EdgeInsets.only(left: 4),
                child: Text(
                  field.errorText!,
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.copyWith(color: AppColors.danger),
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}
