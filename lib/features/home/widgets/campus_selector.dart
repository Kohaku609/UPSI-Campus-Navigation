import 'package:flutter/material.dart';
import '../../../core/app_theme.dart';
import '../../../core/campus.dart';

class CampusSelector extends StatelessWidget {
  const CampusSelector({
    super.key,
    required this.selected,
    required this.onSelect,
    this.showTitle = true,
  });
  final bool showTitle;
  final Campus selected;
  final ValueChanged<Campus> onSelect;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Material(
        color: const Color(0xFFE7EEF6),
        borderRadius: BorderRadius.circular(17),
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final c in Campus.values)
                  Expanded(
                    child: Semantics(
                      selected: c == selected,
                      child: TextButton(
                        key: ValueKey(c),
                        style: TextButton.styleFrom(
                          backgroundColor: c == selected ? AppTheme.blue : null,
                          foregroundColor: c == selected
                              ? Colors.white
                              : AppTheme.muted,
                          minimumSize: const Size(0, 42),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5,
                            vertical: 8,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(13),
                          ),
                        ),
                        onPressed: () => onSelect(c),
                        child: Text(
                          '${c.code} · ${c.label}',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
      if (showTitle) ...[
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.location_on_rounded,
              size: 16,
              color: AppTheme.green,
            ),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                selected.title,
                textAlign: TextAlign.center,
                style: AppTheme.supporting.copyWith(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ],
    ],
  );
}
