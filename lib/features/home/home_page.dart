import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/app_theme.dart';
import '../../core/campus.dart';
import '../../core/campus_place.dart';
import '../help/help_sheet.dart';
import '../auth/account_page.dart';
import '../auth/account_service.dart';
import '../feedback/feedback_page.dart';
import '../feedback/feedback_service.dart';
import '../map/campus_map.dart';
import '../nearby/location_service.dart';
import '../nearby/nearby_sheet.dart';
import '../search/search_sheet.dart';
import '../welcome/welcome_page.dart';
import 'widgets/campus_selector.dart';
import 'widgets/home_header.dart';
import 'widgets/home_navigation.dart';
import '../../core/meta_footer.dart';
import 'widgets/popular_locations.dart';
import 'widgets/quick_actions.dart';

/// Rajah 3.3 — skrin utama. Susunan seksyen dan tindakan bermula di sini.
class HomePage extends StatefulWidget {
  const HomePage({
    super.key,
    this.map = const CampusMap(),
    this.location = const LocationService(),
    this.account = const AccountService(),
  });

  final CampusMap map;
  final LocationService location;
  final AccountService account;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _scroll = ScrollController();
  late Campus _campus = widget.map.campus;
  late Future<bool> _canSubmitFeedback = _checkFeedbackAccess();
  CampusMap get _map => _campus == widget.map.campus
      ? widget.map
      : CampusMap(campus: _campus, location: widget.map.location);

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _search({Category? category, bool focus = true}) {
    showSearchSheet(context, _map, category: category, focus: focus);
  }

  void _openMap() => _map.open(context);
  void _help() => showHelpSheet(context);
  Future<bool> _checkFeedbackAccess() async {
    if (widget.account.user == null) return true;
    return !await widget.account.isAdmin();
  }

  Future<void> _account() async {
    final result = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => AccountPage(account: widget.account)),
    );
    if (!mounted) return;
    if (result == false) {
      Navigator.of(context).pushAndRemoveUntil<void>(
        MaterialPageRoute(
          builder: (_) => WelcomePage(
            account: widget.account,
            initialCampus: _campus,
            openLogin: true,
          ),
        ),
        (_) => false,
      );
    } else {
      final canSubmit = _checkFeedbackAccess();
      setState(() {
        _canSubmitFeedback = canSubmit;
      });
    }
  }

  void _nearby() => showNearbySheet(context, widget.location, _map);
  void _feedback() => Navigator.of(context).push<void>(
    MaterialPageRoute(
      builder: (_) => FeedbackPage(
        service: FeedbackService(widget.account),
        campus: _campus,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: AppTheme.sky,
        bottomNavigationBar: HomeNavigation(
          onHome: () => _scroll.animateTo(
            0,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOut,
          ),
          onMap: _openMap,
          onSearch: _search,
          onHelp: _help,
        ),
        body: SafeArea(
          bottom: false,
          child: ColoredBox(
            color: AppTheme.mist,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: ListView(
                  controller: _scroll,
                  padding: EdgeInsets.zero,
                  children: [
                    ColoredBox(
                      color: AppTheme.sky,
                      child: Padding(
                        padding: const EdgeInsets.only(top: 20),
                        child: HomeHeader(
                          campus: _campus,
                          onSearch: _search,
                          onMap: _openMap,
                          onAccount: _account,
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 22),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          CampusSelector(
                            selected: _campus,
                            onSelect: (campus) =>
                                setState(() => _campus = campus),
                          ),
                          const SizedBox(height: 16),
                          QuickActions(
                            onMap: _openMap,
                            onSearch: _search,
                            onNearby: _nearby,
                            onHelp: _help,
                          ),
                          const SizedBox(height: 14),
                          FutureBuilder<bool>(
                            future: _canSubmitFeedback,
                            builder: (context, access) {
                              if (access.connectionState !=
                                      ConnectionState.done ||
                                  access.data != true) {
                                return const SizedBox.shrink();
                              }
                              return Material(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(16),
                                child: ListTile(
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16),
                                    side: const BorderSide(
                                      color: AppTheme.border,
                                    ),
                                  ),
                                  leading: const Icon(
                                    Icons.rate_review_outlined,
                                    color: AppTheme.blue,
                                  ),
                                  title: const Text(
                                    'Feedback & reports',
                                    style: AppTheme.heading,
                                  ),
                                  subtitle: const Text(
                                    'Send suggestions or report a problem',
                                    style: AppTheme.supporting,
                                  ),
                                  trailing: const Icon(
                                    Icons.chevron_right_rounded,
                                  ),
                                  onTap: _feedback,
                                ),
                              );
                            },
                          ),
                          const SizedBox(height: 6),
                          PopularLocations(
                            campus: _campus,
                            onSeeAll: () => _search(focus: false),
                            onCategory: (category) =>
                                _search(category: category, focus: false),
                          ),
                          const MetaFooter(),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
