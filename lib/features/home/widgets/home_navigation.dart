import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/app_theme.dart';

class HomeNavigation extends StatelessWidget {
  const HomeNavigation({
    super.key,
    required this.onHome,
    required this.onMap,
    required this.onSearch,
    required this.onHelp,
  });

  final VoidCallback onHome;
  final VoidCallback onMap;
  final VoidCallback onSearch;
  final VoidCallback onHelp;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: AppTheme.border)),
        boxShadow: [
          BoxShadow(
            color: Color(0x0916304A),
            blurRadius: 18,
            offset: Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            _item('Home', LucideIcons.house, onHome, selected: true),
            _item('Map', LucideIcons.map, onMap),
            _item('Search', LucideIcons.search, onSearch),
            _item('Help', LucideIcons.circleQuestionMark, onHelp),
          ],
        ),
      ),
    );
  }

  Widget _item(
    String label,
    IconData icon,
    VoidCallback onTap, {
    bool selected = false,
  }) {
    final color = selected ? AppTheme.blue : AppTheme.muted;
    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 9),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  alignment: Alignment.center,
                  width: 60,
                  height: 32,
                  decoration: BoxDecoration(
                    color: selected ? AppTheme.ice : Colors.transparent,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Icon(
                    selected ? Icons.home_rounded : icon,
                    size: selected ? 24 : 21,
                    color: color,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  label,
                  style: TextStyle(
                    color: color,
                    fontSize: 11.5,
                    height: 1.35,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
