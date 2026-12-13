import 'package:material_ui/material_ui.dart';

import 'app_text_field.dart';

/// A dropdown-style field that opens a bottom sheet with the options.
/// (Works the same on every Flutter version and is easy to tap on a phone.)
class AppPickerField extends StatelessWidget {
  const AppPickerField({
    super.key,
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
    this.icon,
    this.enabled = true,
  });

  final String label;
  final String value;
  final List<String> options;
  final ValueChanged<String> onChanged;
  final IconData? icon;
  final bool enabled;

  Future<void> _openSheet(BuildContext context) async {
    final selected = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheetContext) {
        final maxHeight = MediaQuery.sizeOf(sheetContext).height * 0.6;
        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: maxHeight),
            child: ListView(
              shrinkWrap: true,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
                  child: Text(
                    label,
                    style: Theme.of(sheetContext).textTheme.titleMedium,
                  ),
                ),
                for (final option in options)
                  ListTile(
                    title: Text(option),
                    trailing: option == value ? const Icon(Icons.check) : null,
                    onTap: () => Navigator.of(sheetContext).pop(option),
                  ),
              ],
            ),
          ),
        );
      },
    );

    if (selected != null) onChanged(selected);
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: enabled ? () => _openSheet(context) : null,
      child: InputDecorator(
        decoration: appInputDecoration(
          context,
          label: label,
          icon: icon,
          suffix: const Icon(Icons.arrow_drop_down),
        ),
        child: Text(value),
      ),
    );
  }
}
