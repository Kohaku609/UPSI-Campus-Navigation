import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/app_theme.dart';
import '../../core/meta_footer.dart';
import '../../core/campus.dart';
import '../../core/campus_landscape.dart';
import '../home/home_page.dart';
import '../auth/account_page.dart';
import '../auth/account_service.dart';
import '../home/widgets/campus_selector.dart';
import '../map/campus_map.dart';

/// Rajah 3.3. Choose a campus before opening the account page.
class WelcomePage extends StatefulWidget {
  const WelcomePage({
    super.key,
    this.account = const AccountService(),
    this.initialCampus = Campus.ksajs,
    this.openLogin = false,
  });
  final AccountService account;
  final Campus initialCampus;
  final bool openLogin;
  @override
  State<WelcomePage> createState() => _WelcomePageState();
}

class _WelcomePageState extends State<WelcomePage> {
  late Campus _campus = widget.initialCampus;

  @override
  void initState() {
    super.initState();
    if (widget.openLogin) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _openAccount();
      });
    }
  }

  void _explore() {
    final map = CampusMap(campus: _campus);
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => HomePage(map: map, account: widget.account),
        settings: const RouteSettings(name: '/home'),
      ),
    );
  }

  Future<void> _openAccount() async {
    final signedIn = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => AccountPage(account: widget.account)),
    );
    if (!mounted) return;
    if (signedIn == true) {
      _explore();
    } else if (signedIn == false) {
      await _openAccount();
    } else {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).height < 650;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: AppTheme.sky,
        body: SafeArea(
          bottom: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: LayoutBuilder(
                builder: (context, box) => SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: box.maxHeight),
                    child: IntrinsicHeight(
                      child: Column(
                        children: [
                          Expanded(child: _intro(box, compact)),
                          _choice(compact),
                          const SafeArea(
                            top: false,
                            child: MetaFooter(compact: true),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _intro(BoxConstraints box, bool compact) => DecoratedBox(
    decoration: const BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [AppTheme.sky, Color(0xFFE9FBFF), Color(0xFFFFF2CE)],
        stops: [0, 0.62, 0.93],
      ),
    ),
    child: Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        const Spacer(),
        Padding(
          padding: EdgeInsets.fromLTRB(20, compact ? 10 : 26, 20, 0),
          child: Column(
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.78),
                  borderRadius: BorderRadius.circular(30),
                ),
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        LucideIcons.navigation,
                        size: 14,
                        color: AppTheme.blue,
                      ),
                      SizedBox(width: 7),
                      Flexible(
                        child: Text(
                          'Tanjong Malim, Perak',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: AppTheme.ink,
                            fontWeight: FontWeight.w500,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(height: compact ? 14 : 24),
              Text.rich(
                const TextSpan(
                  text: 'UPSI Campus\n',
                  children: [
                    TextSpan(
                      text: 'Navigation',
                      style: TextStyle(color: AppTheme.blue),
                    ),
                  ],
                ),
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppTheme.ink,
                  fontSize: compact ? 31 : 39,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -1.25,
                  height: 1.14,
                ),
              ),
              if (!compact) ...[
                const SizedBox(height: 15),
                const Text(
                  'Find a building, explore nearby places\nand get directions across both campuses.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Color(0xFF3A596D),
                    fontSize: 13,
                    height: 1.6,
                  ),
                ),
              ],
            ],
          ),
        ),
        const Spacer(),
        const SizedBox(height: 20),
        if (box.maxHeight >= 480)
          SizedBox(
            height: (box.maxWidth * 0.45).clamp(130, 255).toDouble(),
            width: double.infinity,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 260),
              layoutBuilder: (child, previous) =>
                  Stack(fit: StackFit.expand, children: [...previous, ?child]),
              child: CampusLandscape(
                key: ValueKey(_campus.code),
                campus: _campus,
              ),
            ),
          ),
      ],
    ),
  );

  Widget _choice(bool compact) => ColoredBox(
    color: Colors.white,
    child: SafeArea(
      top: false,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              22,
              compact ? 16 : 26,
              22,
              compact ? 12 : 26,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Choose your campus', style: AppTheme.heading),
                const SizedBox(height: 13),
                CampusSelector(
                  selected: _campus,
                  onSelect: (c) => setState(() => _campus = c),
                ),
                SizedBox(height: compact ? 14 : 26),
                FilledButton(
                  onPressed: _openAccount,
                  style: FilledButton.styleFrom(minimumSize: const Size(0, 56)),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Flexible(
                        child: Text(
                          widget.account.user == null
                              ? 'Log in / Register'
                              : 'Your account',
                          textAlign: TextAlign.center,
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Icon(LucideIcons.arrowRight, size: 20),
                    ],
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
