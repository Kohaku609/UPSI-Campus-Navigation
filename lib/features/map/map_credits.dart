import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/app_theme.dart';
import '../../core/campus_sheet.dart';

/// Pautan ini hanya untuk membaca lesen. Peta dan pin kekal di skrin Flutter.
class MapCredits extends StatelessWidget {
  const MapCredits({
    super.key,
    required this.satellite,
    this.offline = false,
    this.recent = false,
    this.global = false,
  });
  final bool satellite;
  final bool offline;
  final bool recent;
  final bool global;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xF5FFFFFF),
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () => showCampusSheet<void>(
          context,
          title: 'Map credits',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (recent) ...[
                const Text(
                  'UPSI · Sentinel-2, 10 m per pixel. Contains modified Copernicus Sentinel data 2026. Cloud-filtered imagery from 29 Sep to 13 Dec 2026. PKU pin: 5 Dec 2026. Zooming in shows mapped buildings, roads and water over the original photo. Coverage varies.',
                  style: AppTheme.supporting,
                ),
                _link(
                  'Copernicus Sentinel-2',
                  'https://registry.opendata.aws/sentinel-2-l2a-cogs/',
                ),
              ],
              if (global) ...[
                const Text(
                  'Sentinel-2 cloudless 2024 by EOX IT Services GmbH. '
                  'Contains modified Copernicus Sentinel data 2024. '
                  'This satellite view is for non-commercial use. At close zoom, building outlines, roads and paths come from OpenStreetMap. The imagery resolution is 10 m.',
                  style: AppTheme.supporting,
                ),
                _link('EOX Maps', 'https://maps.eox.at/'),
                _link('EOxCloudless', 'https://cloudless.eox.at/'),
                _link(
                  'CC BY-NC-SA 4.0',
                  'https://creativecommons.org/licenses/by-nc-sa/4.0/',
                ),
              ],
              const Text(
                'Map data © OpenStreetMap contributors, available under the Open Database License.',
                style: AppTheme.supporting,
              ),
              _link(
                'OpenStreetMap copyright',
                'https://www.openstreetmap.org/copyright',
              ),
              _link('Fix the map', 'https://www.openstreetmap.org/fixthemap'),
              _link(
                'Driving routes · OSRM / FOSSGIS',
                'https://routing.openstreetmap.de/about.html',
              ),
            ],
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          child: Text(
            satellite
                ? [
                    if (recent) 'UPSI · Sentinel-2 · Sep–Dec 2026',
                    if (global) 'Outside UPSI · © EOX · CC BY-NC-SA',
                    'Details © OpenStreetMap contributors',
                  ].join('\n')
                : '${offline ? "Offline · " : ""}© OpenStreetMap contributors',
            style: const TextStyle(fontSize: 10, color: AppTheme.ink),
          ),
        ),
      ),
    );
  }

  Widget _link(String text, String url) => Builder(
    builder: (context) => TextButton(
      onPressed: () async {
        try {
          if (await launchUrl(
            Uri.parse(url),
            mode: LaunchMode.inAppBrowserView,
          )) {
            return;
          }
        } on Exception {
          // Some devices have no browser that supports an in-app tab.
        }
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Could not open the link. Check your browser.'),
            ),
          );
        }
      },
      child: Text(text),
    ),
  );
}
