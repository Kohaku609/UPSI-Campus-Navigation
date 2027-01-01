import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/app_theme.dart';

class QuickActions extends StatelessWidget {
  const QuickActions({
    super.key,
    required this.onMap,
    required this.onSearch,
    required this.onNearby,
    required this.onHelp,
  });
  final VoidCallback onMap, onSearch, onNearby, onHelp;

  @override
  Widget build(BuildContext context) {
    final actions = [
      _Action(
        'Campus Map',
        LucideIcons.map,
        AppTheme.blue,
        AppTheme.ice,
        onMap,
      ),
      _Action(
        'Search Destination',
        LucideIcons.search,
        AppTheme.green,
        AppTheme.mint,
        onSearch,
      ),
      _Action(
        'Nearby Facilities',
        LucideIcons.compass,
        const Color(0xFF7744B2),
        const Color(0xFFEFE7FF),
        onNearby,
      ),
      _Action(
        'Help',
        LucideIcons.circleQuestionMark,
        const Color(0xFFB04A15),
        const Color(0xFFFFECD9),
        onHelp,
      ),
    ];
    return LayoutBuilder(
      builder: (context, box) {
        final scale = MediaQuery.textScalerOf(context).scale(12) / 12;
        final count = box.maxWidth >= 302 * scale ? 4 : 2;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Quick actions', style: AppTheme.heading),
            const SizedBox(height: 8),
            for (int i = 0; i < actions.length; i += count)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final action in actions.skip(i).take(count))
                    Expanded(child: action),
                ],
              ),
          ],
        );
      },
    );
  }
}

class _Action extends StatelessWidget {
  const _Action(this.label, this.icon, this.ink, this.fill, this.onTap);
  final String label;
  final IconData icon;
  final Color ink, fill;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    type: MaterialType.transparency,
    child: InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
        child: Column(
          children: [
            Ink(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: fill,
                borderRadius: BorderRadius.circular(19),
              ),
              child: Icon(icon, color: ink, size: 25),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppTheme.ink,
                fontSize: 11.6,
                letterSpacing: -0.2,
                height: 1.35,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
