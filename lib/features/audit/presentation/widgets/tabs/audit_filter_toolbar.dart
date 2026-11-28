import 'package:flutter/material.dart';
import '../../../../../core/theme/app_colors.dart';

/// Toolbar pencarian dengan pilihan filter sementara hingga diterapkan.
class AuditFilterToolbar extends StatelessWidget {
  const AuditFilterToolbar({super.key, required this.controller, required this.hint,
    required this.groups, required this.values, required this.defaults,
    required this.onSearch, required this.onApply});

  final TextEditingController controller;
  final String hint;
  final Map<String, Map<String, String>> groups;
  final List<String> values;
  final List<String> defaults;
  final VoidCallback onSearch;
  final ValueChanged<List<String>> onApply;

  Future<void> _openFilters(BuildContext context) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final draft = List<String>.of(values);
    final result = await showModalBottomSheet<List<String>>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (context) => StatefulBuilder(builder: (context, update) {
        return SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
            Row(children: [
              Expanded(child: Text('Filter', style: Theme.of(context).textTheme.titleLarge)),
              IconButton(tooltip: 'Tutup filter', onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close)),
            ]),
            for (var i = 0; i < groups.length; i++) ...[
              const SizedBox(height: 16),
              Text(groups.keys.elementAt(i), style: Theme.of(context).textTheme.titleSmall),
              const SizedBox(height: 8),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final option in groups.values.elementAt(i).entries)
                  ChoiceChip(
                    label: Text(option.value),
                    selected: draft[i] == option.key,
                    onSelected: (_) => update(() => draft[i] = option.key),
                  ),
              ]),
            ],
            const SizedBox(height: 24),
            Row(children: [
              Expanded(child: OutlinedButton(onPressed: () => update(() {
                for (var i = 0; i < draft.length; i++) { draft[i] = defaults[i]; }
              }), child: const Text('Reset'))),
              const SizedBox(width: 12),
              Expanded(child: ElevatedButton(onPressed: () => Navigator.pop(context, draft), child: const Text('Terapkan'))),
            ]),
          ]),
        );
      }),
    );
    if (result != null && context.mounted) onApply(result);
  }

  @override
  Widget build(BuildContext context) {
    final count = List.generate(values.length, (i) => values[i] != defaults[i]).where((active) => active).length;
    return Container(
      color: AppColors.surface,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(children: [
        Expanded(child: ValueListenableBuilder<TextEditingValue>(
          valueListenable: controller,
          builder: (context, value, _) => TextField(
            controller: controller,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: hint,
              prefixIcon: const Icon(Icons.search, size: 18),
              suffixIcon: value.text.isEmpty ? null : IconButton(
                tooltip: 'Hapus pencarian',
                icon: const Icon(Icons.close, size: 18),
                onPressed: () { controller.clear(); onSearch(); },
              ),
              isDense: true,
              filled: true,
              fillColor: AppColors.canvas,
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
            ),
            onSubmitted: (_) => onSearch(),
          ),
        )),
        const SizedBox(width: 8),
        IconButton(
          tooltip: count == 0 ? 'Filter' : 'Filter: $count kategori aktif',
          style: IconButton.styleFrom(
            minimumSize: const Size(48, 48),
            foregroundColor: count == 0 ? AppColors.textSecondary : AppColors.primaryPurple,
            backgroundColor: AppColors.canvas,
          ),
          onPressed: () => _openFilters(context),
          icon: Badge(isLabelVisible: count > 0, label: Text('$count'), child: const Icon(Icons.filter_list)),
        ),
      ]),
    );
  }
}
