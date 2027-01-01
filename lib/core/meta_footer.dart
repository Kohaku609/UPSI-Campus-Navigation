import 'package:flutter/material.dart';

import 'app_theme.dart';

class MetaFooter extends StatelessWidget {
  const MetaFooter({super.key, this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: compact ? 4 : 24, horizontal: 8),
      child: Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 10,
        runSpacing: 8,
        children: [
          Image.asset(
            'assets/branding/meta_logo.png',
            width: compact ? 40 : 58,
            height: compact ? 22 : 32,
            fit: BoxFit.contain,
            semanticLabel: 'Faculty of Computing and Meta-Technology UPSI',
          ),
          Text(
            '© Powered by META',
            style: AppTheme.supporting.copyWith(fontSize: compact ? 11 : 14),
          ),
        ],
      ),
    );
  }
}
