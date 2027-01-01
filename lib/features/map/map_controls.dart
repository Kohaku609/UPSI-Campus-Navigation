import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/app_theme.dart';

class MapControls extends StatelessWidget {
  const MapControls({
    super.key,
    required this.satellite,
    required this.locating,
    required this.onSearch,
    required this.onLocate,
    required this.onCampus,
    required this.onLayer,
    required this.onZoom,
    this.onOffline,
    this.offline = false,
  });

  final bool satellite;
  final bool locating;
  final VoidCallback onSearch;
  final VoidCallback onLocate;
  final VoidCallback onCampus;
  final ValueChanged<bool> onLayer;
  final ValueChanged<double> onZoom;
  final VoidCallback? onOffline;
  final bool offline;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final compact = size.height < 520 && size.width >= 440;
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            _surface(
              Row(
                children: [
                  BackButton(onPressed: () => Navigator.pop(context)),
                  Expanded(
                    child: InkWell(
                      onTap: onSearch,
                      child: const Padding(
                        padding: EdgeInsets.symmetric(vertical: 15),
                        child: Row(
                          children: [
                            Icon(
                              LucideIcons.search,
                              size: 19,
                              color: AppTheme.blue,
                            ),
                            SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'Search on map',
                                style: TextStyle(
                                  fontWeight: FontWeight.w500,
                                  fontSize: 14,
                                  color: AppTheme.muted,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  if (onOffline != null)
                    IconButton(
                      tooltip: offline ? 'Use online map' : 'Use offline map',
                      onPressed: onOffline,
                      icon: Icon(
                        offline
                            ? Icons.cloud_done_rounded
                            : Icons.cloud_off_outlined,
                        color: offline ? AppTheme.green : AppTheme.muted,
                        size: 21,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: _surface(
                    Padding(
                      padding: const EdgeInsets.all(4),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _layer(
                            offline ? 'Offline' : 'Map',
                            LucideIcons.map,
                            false,
                          ),
                          _layer('Satellite', LucideIcons.satellite, true),
                        ],
                      ),
                    ),
                  ),
                ),
                _surface(
                  Flex(
                    direction: compact ? Axis.horizontal : Axis.vertical,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: 'My location',
                        style: IconButton.styleFrom(
                          backgroundColor: AppTheme.blue,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        onPressed: locating ? null : onLocate,
                        icon: locating
                            ? const SizedBox.square(
                                dimension: 19,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(
                                LucideIcons.locateFixed,
                                color: Colors.white,
                                size: 22,
                              ),
                      ),
                      if (!compact)
                        const SizedBox(
                          width: 30,
                          child: Divider(height: 1, color: AppTheme.border),
                        ),
                      IconButton(
                        tooltip: 'Back to campus',
                        icon: const Icon(
                          LucideIcons.school,
                          color: AppTheme.ink,
                          size: 21,
                        ),
                        onPressed: onCampus,
                      ),
                      if (!compact)
                        const SizedBox(
                          width: 30,
                          child: Divider(height: 1, color: AppTheme.border),
                        ),
                      IconButton(
                        tooltip: 'Zoom in',
                        icon: const Icon(Icons.add_rounded),
                        onPressed: () => onZoom(1),
                      ),
                      IconButton(
                        tooltip: 'Zoom out',
                        icon: const Icon(Icons.remove_rounded),
                        onPressed: () => onZoom(-1),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _layer(String label, IconData icon, bool value) {
    final active = satellite == value;
    final color = active ? Colors.white : AppTheme.ink;
    return Flexible(
      child: Semantics(
        selected: active,
        button: true,
        child: Material(
          color: active ? AppTheme.blue : Colors.white,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            onTap: () => onLayer(value),
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 16, color: color),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: color,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _surface(Widget child) => Material(
    elevation: 7,
    shadowColor: const Color(0x44132E49),
    color: Colors.white,
    surfaceTintColor: Colors.transparent,
    clipBehavior: Clip.antiAlias,
    borderRadius: BorderRadius.circular(19),
    child: child,
  );
}
