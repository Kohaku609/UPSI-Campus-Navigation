import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/app_theme.dart';
import '../../../core/campus.dart';
import '../../../core/campus_landscape.dart';

String greetingFor(int hour) => switch (hour) {
  < 12 => 'Good morning,',
  < 18 => 'Good afternoon,',
  _ => 'Good evening,',
};

class HomeHeader extends StatelessWidget {
  const HomeHeader({
    super.key,
    required this.campus,
    required this.onSearch,
    required this.onMap,
    this.onAccount,
  });

  final Campus campus;
  final VoidCallback onSearch;
  final VoidCallback onMap;
  final VoidCallback? onAccount;

  @override
  Widget build(BuildContext context) {
    final hour = DateTime.now().hour;
    return Stack(
      alignment: Alignment.bottomCenter,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 26),
          child: DecoratedBox(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [AppTheme.sky, Color(0xFFE8FAFF), Color(0xFFFFF4CB)],
                stops: [0, 0.52, 0.85],
              ),
            ),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  hour >= 18 || hour < 6
                                      ? LucideIcons.moon
                                      : LucideIcons.sun,
                                  color: AppTheme.blue,
                                  size: 16,
                                ),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    greetingFor(hour),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w500,
                                      color: Color(0xFF355572),
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const Text(
                              'Explore UPSI',
                              style: TextStyle(
                                fontSize: 28,
                                letterSpacing: -1.05,
                                height: 1.25,
                                color: AppTheme.ink,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton.filled(
                        tooltip: 'Open UPSI campus map',
                        onPressed: onMap,
                        style: IconButton.styleFrom(
                          minimumSize: const Size.square(48),
                          backgroundColor: Colors.white,
                          foregroundColor: AppTheme.blue,
                        ),
                        icon: const Icon(LucideIcons.mapPinned, size: 23),
                      ),
                      if (onAccount != null) ...[
                        const SizedBox(width: 8),
                        IconButton.filled(
                          tooltip: 'Account',
                          onPressed: onAccount,
                          style: IconButton.styleFrom(
                            minimumSize: const Size.square(44),
                            backgroundColor: Colors.white,
                            foregroundColor: AppTheme.blue,
                          ),
                          icon: const Icon(
                            Icons.person_outline_rounded,
                            size: 23,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (MediaQuery.sizeOf(context).height < 480)
                  const SizedBox(height: 48)
                else
                  AspectRatio(
                    aspectRatio: 400 / 158,
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 220),
                      layoutBuilder: (child, previous) => Stack(
                        fit: StackFit.expand,
                        children: [...previous, ?child],
                      ),
                      child: CampusLandscape(
                        key: ValueKey(campus.code),
                        campus: campus,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        Positioned.fill(
          top: null,
          child: ColoredBox(
            color: AppTheme.mist,
            child: const SizedBox(height: 26),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Semantics(
            container: true,
            button: true,
            child: Material(
              color: Colors.white,
              elevation: 7,
              shadowColor: const Color(0x35163651),
              borderRadius: BorderRadius.circular(18),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: onSearch,
                child: const Padding(
                  padding: EdgeInsets.fromLTRB(16, 15, 15, 15),
                  child: Row(
                    children: [
                      Icon(LucideIcons.search, color: AppTheme.blue, size: 22),
                      SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Search building or facility',
                          style: TextStyle(
                            color: AppTheme.muted,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      SizedBox(width: 6),
                      Icon(
                        LucideIcons.arrowRight,
                        color: AppTheme.blue,
                        size: 19,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
