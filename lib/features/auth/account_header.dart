import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../../core/campus.dart';
import '../../core/campus_landscape.dart';

class AccountHeader extends StatelessWidget {
  const AccountHeader({super.key});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(26),
      child: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppTheme.sky, AppTheme.ice, Color(0xFFFFF2CE)],
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: AppTheme.blue,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Icon(
                      Icons.near_me_rounded,
                      color: Colors.white,
                      size: 27,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      'UPSI Campus\nNavigation',
                      style: AppTheme.heading.copyWith(
                        fontSize: 20,
                        height: 1.2,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const AspectRatio(
              aspectRatio: 3.2,
              child: CampusLandscape(campus: Campus.ksajs),
            ),
          ],
        ),
      ),
    );
  }
}
