import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/app_theme.dart';
import '../../core/campus_sheet.dart';

void showHelpSheet(BuildContext context) {
  showCampusSheet(
    context,
    title: 'Help',
    child: const Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 20,
      children: [
        _Tip(
          LucideIcons.search,
          'Find a destination',
          'Choose KSAJS (Lama) or KSAS (Baru) on Home. Try “FKMT” in KSAJS or “Blok 8” in KSAS. Tap a result to see its details.',
        ),
        _Tip(
          LucideIcons.map,
          'Open the map',
          'Open Campus Map to search or select a pin. Numbered pins group nearby places. Satellite shows the 2026 campus image offline. Zoom in for road lines, building outlines and pin labels. Tap Map to return to street view.',
        ),
        _Tip(
          Icons.local_police_rounded,
          'Campus security',
          'Search for Polis Bantuan. At KSAJS use the East Gate security post. At KSAS check the signs near Dewan Kuliah Pusat and Padang Kawad. The office entrances are unverified.',
        ),
        _Tip(
          LucideIcons.clock,
          'Plan a route',
          'In Location details, tap Choose starting point. Select KSAJS or KSAS for your start. Walk on campus or drive to UPSI from connected roads in Peninsular Malaysia. Online driving directions use OSRM. Route requests include the start and destination and may be logged by the provider.',
        ),
        _Tip(
          Icons.cloud_off_outlined,
          'Use the offline map',
          'On the OpenStreetMap screen, tap the cloud icon beside the search bar. The campus map and walking directions work without internet. Tap the cloud again to return online.',
        ),
        _Tip(
          LucideIcons.footprints,
          'Get directions',
          'Choose My location for GPS guidance or Choose a campus start for a preview. Tap Steps to see turns. Driving times exclude live traffic. Dotted links are estimates. Check road signs and campus access.',
        ),
        _Tip(
          Icons.navigation_rounded,
          'Follow your movement',
          'Choose My location and tap Start. The blue dot turns into an arrow as you move. Drag the map to explore. Tap Recenter to follow again.',
        ),
        _Tip(
          Icons.play_circle_outline_rounded,
          'Try a simulation',
          'Away from campus? Choose a campus start and tap Simulate trip. A purple arrow follows the route automatically. Pause or end the simulation at any time.',
        ),
        _Tip(
          LucideIcons.locateFixed,
          'See your location',
          'Tap the target icon and allow location access to show your position. The school icon brings you back to campus. On an Android emulator use Extended controls → Location → Set location to choose your test position.',
        ),
        _Tip(
          LucideIcons.compass,
          'Find nearby facilities',
          'Nearby lists straight-line distances. Directions estimates walking distance and time along the route. You can search and preview a route without GPS.',
        ),
        _Tip(
          LucideIcons.mapPin,
          'Check the pin',
          'Estimated pins come from campus plans. A complex pin or nearby landmark can serve several destinations. Check signs for the correct block and entrance.',
        ),
      ],
    ),
  );
}

class _Tip extends StatelessWidget {
  const _Tip(this.icon, this.heading, this.text);
  final IconData icon;
  final String heading;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 40,
          height: 40,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppTheme.ice,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(icon, color: AppTheme.blue, size: 20),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(heading, style: AppTheme.heading.copyWith(fontSize: 14)),
              const SizedBox(height: 5),
              Text(text, style: AppTheme.supporting),
            ],
          ),
        ),
      ],
    );
  }
}
