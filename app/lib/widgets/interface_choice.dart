import 'package:flutter/material.dart';
import 'package:droiddesk/models/linux_interface.dart';
import 'package:droiddesk/theme/droid_theme.dart';

/// Arayüz seçim kartları. Root'lu telefonlar chroot kullanır; Lomiri orada henüz yok.
class InterfaceChoice extends StatelessWidget {
  final LinuxInterface selected;
  final ValueChanged<LinuxInterface> onChanged;
  final bool rooted;
  final Set<String> installed;

  const InterfaceChoice({
    super.key,
    required this.selected,
    required this.onChanged,
    required this.rooted,
    this.installed = const {},
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (final item in LinuxInterface.values) ...[
          _card(item),
          if (item != LinuxInterface.values.last) const SizedBox(height: 12),
        ],
      ],
    );
  }

  Widget _card(LinuxInterface item) {
    final enabled = !rooted || item == LinuxInterface.xfce;
    final active = enabled && item == selected;
    final note = !enabled
        ? 'Root’lu telefonlarda henüz yok'
        : installed.contains(item.id)
        ? 'Kurulu'
        : 'En az ${item.minFreeGB} GB boş alan';
    return Semantics(
      button: true,
      selected: active,
      enabled: enabled,
      child: Opacity(
        opacity: enabled ? 1 : 0.45,
        child: Material(
          color: active
              ? DroidTheme.primary.withValues(alpha: 0.12)
              : DroidTheme.cardBg,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(DroidTheme.radiusMd),
            side: BorderSide(
              color: active ? DroidTheme.primary : DroidTheme.surfaceBorder,
              width: active ? 2 : 1,
            ),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(DroidTheme.radiusMd),
            onTap: enabled ? () => onChanged(item) : null,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Icon(
                    item.icon,
                    size: 30,
                    color: active ? DroidTheme.primary : DroidTheme.textMuted,
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(item.title, style: DroidTheme.headingSm),
                        const SizedBox(height: 3),
                        Text(item.subtitle, style: DroidTheme.bodySm),
                        const SizedBox(height: 3),
                        Text(
                          note,
                          style: DroidTheme.bodySm.copyWith(
                            color: DroidTheme.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    active
                        ? Icons.check_circle_rounded
                        : Icons.circle_outlined,
                    color: active ? DroidTheme.primary : DroidTheme.textDim,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
