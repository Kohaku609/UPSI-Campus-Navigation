import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'app_theme.dart';
import 'meta_footer.dart';

/// Panel untuk tindakan dari Home. Semua panel boleh ditutup dengan Back,
/// butang pangkah atau leretan ke bawah.
Future<T?> showCampusSheet<T>(
  BuildContext context, {
  required String title,
  required Widget child,
  bool expanded = false,
}) {
  FocusManager.instance.primaryFocus?.unfocus();
  return showModalBottomSheet<T>(
    context: context,
    useSafeArea: true,
    isScrollControlled: true,
    constraints: const BoxConstraints(maxWidth: 560),
    builder: (context) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        top: false,
        child: FractionallySizedBox(
          heightFactor: expanded ? 0.9 : null,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 9),
              Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFD0DBE6),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(21, 4, 8, 5),
                child: Row(
                  children: [
                    Expanded(child: Text(title, style: AppTheme.heading)),
                    IconButton(
                      tooltip: 'Close',
                      style: IconButton.styleFrom(
                        backgroundColor: AppTheme.field,
                        foregroundColor: AppTheme.ink,
                      ),
                      icon: const Icon(LucideIcons.x, size: 19),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
              ),
              if (expanded)
                Expanded(child: child)
              else
                Flexible(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(21, 4, 21, 24),
                    child: child,
                  ),
                ),
              const MetaFooter(compact: true),
            ],
          ),
        ),
      ),
    ),
  );
}
