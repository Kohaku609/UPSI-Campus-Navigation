import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/app_theme.dart';
import '../auth/password_page.dart';
import '../feedback/feedback_service.dart';
import '../feedback/my_feedback_page.dart';
import 'edit_profile_page.dart';
import 'profile_avatar.dart';
import 'profile_service.dart';

/// Signed-in account view shared by regular users and administrators.
class ProfilePage extends StatefulWidget {
  const ProfilePage({
    super.key,
    required this.user,
    required this.service,
    required this.admin,
    required this.onRetryRole,
    required this.onAdmin,
    required this.onContinue,
    required this.onLogout,
    this.busy = false,
    this.statusMessage = const SizedBox.shrink(),
  });

  final User user;
  final ProfileService service;
  final Future<bool> admin;
  final VoidCallback onRetryRole;
  final VoidCallback onAdmin;
  final VoidCallback onContinue;
  final VoidCallback onLogout;
  final bool busy;
  final Widget statusMessage;

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  late Future<ProfileInfo> _profile = widget.service.load();

  void _refresh() {
    final profile = widget.service.load();
    setState(() {
      _profile = profile;
    });
  }

  Future<void> _edit(ProfileInfo profile) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) =>
            EditProfilePage(service: widget.service, profile: profile),
      ),
    );
    if (!mounted || changed != true) return;
    _refresh();
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Profile updated')));
  }

  void _history() => Navigator.of(context).push<void>(
    MaterialPageRoute(
      builder: (_) =>
          MyFeedbackPage(service: FeedbackService(widget.service.account)),
    ),
  );

  Future<void> _changePassword() async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => PasswordPage(account: widget.service.account),
      ),
    );
    if (mounted && changed == true) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Password updated')));
    }
  }

  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 480),
      child: FutureBuilder<ProfileInfo>(
        future: _profile,
        builder: (context, snapshot) {
          final profile = snapshot.data ?? ProfileInfo.fromAccount(widget.user);
          final loading = snapshot.connectionState != ConnectionState.done;
          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
            child: FutureBuilder<bool>(
              future: widget.admin,
              builder: (context, role) {
                final admin =
                    role.connectionState == ConnectionState.done &&
                    role.data == true;
                final regularUser =
                    role.connectionState == ConnectionState.done &&
                    role.data == false;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [AppTheme.sky, AppTheme.ice, Colors.white],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(26),
                        border: Border.all(color: AppTheme.border),
                      ),
                      child: Column(
                        children: [
                          Text(
                            'Your account',
                            style: AppTheme.heading.copyWith(fontSize: 15),
                          ),
                          const SizedBox(height: 18),
                          Container(
                            padding: const EdgeInsets.all(4),
                            decoration: const BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                            ),
                            child: ProfileAvatar(
                              name: profile.displayName,
                              bytes: profile.avatarBytes,
                              url: profile.googleAvatarUrl,
                              size: 88,
                            ),
                          ),
                          const SizedBox(height: 14),
                          Text(
                            profile.displayName,
                            textAlign: TextAlign.center,
                            style: AppTheme.heading.copyWith(fontSize: 24),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            profile.email,
                            textAlign: TextAlign.center,
                            style: AppTheme.supporting,
                          ),
                          const SizedBox(height: 12),
                          if (admin || regularUser)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: admin ? AppTheme.ice : AppTheme.mint,
                                borderRadius: BorderRadius.circular(24),
                              ),
                              child: Text(
                                admin ? 'Administrator' : 'Campus user',
                                style: TextStyle(
                                  color: admin ? AppTheme.blue : AppTheme.green,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          const SizedBox(height: 16),
                          Wrap(
                            alignment: WrapAlignment.center,
                            spacing: 16,
                            runSpacing: 8,
                            children: [
                              Text(
                                profile.birthDate == null
                                    ? 'Birthday: Not set'
                                    : 'Birthday: ${MaterialLocalizations.of(context).formatShortDate(profile.birthDate!)}',
                                style: AppTheme.supporting,
                              ),
                              Text(
                                profile.ageAt(DateTime.now()) == null
                                    ? 'Age: Not set'
                                    : 'Age: ${profile.ageAt(DateTime.now())} years',
                                style: AppTheme.supporting,
                              ),
                              Text(
                                'Status: ${profile.affiliation?.label ?? 'Not set'}',
                                style: AppTheme.supporting,
                              ),
                            ],
                          ),
                          if (loading) ...[
                            const SizedBox(height: 12),
                            const LinearProgressIndicator(),
                          ],
                          if (snapshot.hasError)
                            TextButton(
                              onPressed: _refresh,
                              child: const Text('Retry loading profile'),
                            ),
                          if (role.hasError)
                            TextButton(
                              onPressed: widget.onRetryRole,
                              child: const Text('Retry account permissions'),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: AppTheme.border),
                        boxShadow: const [AppTheme.shadow],
                      ),
                      child: Column(
                        children: [
                          ListTile(
                            leading: const Icon(
                              Icons.edit_outlined,
                              color: AppTheme.blue,
                            ),
                            title: const Text(
                              'Edit profile',
                              style: AppTheme.heading,
                            ),
                            subtitle: const Text(
                              'Name, photo, birthday and campus status',
                              style: AppTheme.supporting,
                            ),
                            trailing: const Icon(Icons.chevron_right_rounded),
                            onTap:
                                !widget.busy &&
                                    !loading &&
                                    !snapshot.hasError &&
                                    widget.service.configured
                                ? () => _edit(profile)
                                : null,
                          ),
                          const Divider(height: 1, indent: 16, endIndent: 16),
                          ListTile(
                            leading: const Icon(
                              Icons.lock_reset_rounded,
                              color: AppTheme.blue,
                            ),
                            title: const Text(
                              'Change password',
                              style: AppTheme.heading,
                            ),
                            subtitle: const Text(
                              'Update your account password',
                              style: AppTheme.supporting,
                            ),
                            trailing: const Icon(Icons.chevron_right_rounded),
                            onTap: widget.busy ? null : _changePassword,
                          ),
                          if (admin || regularUser) ...[
                            const Divider(height: 1, indent: 16, endIndent: 16),
                            ListTile(
                              leading: Icon(
                                admin
                                    ? Icons.admin_panel_settings_outlined
                                    : Icons.rate_review_outlined,
                                color: AppTheme.blue,
                              ),
                              title: Text(
                                admin
                                    ? 'Admin dashboard'
                                    : 'My feedback & reports',
                                style: AppTheme.heading,
                              ),
                              subtitle: Text(
                                admin
                                    ? 'Review campus submissions'
                                    : 'View your submission status',
                                style: AppTheme.supporting,
                              ),
                              trailing: const Icon(Icons.chevron_right_rounded),
                              onTap: widget.busy
                                  ? null
                                  : admin
                                  ? widget.onAdmin
                                  : _history,
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    FilledButton.icon(
                      onPressed: widget.busy ? null : widget.onContinue,
                      icon: const Icon(Icons.map_outlined),
                      label: const Text('Continue to campus'),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: widget.busy ? null : widget.onLogout,
                      icon: const Icon(Icons.logout_rounded),
                      label: const Text('Log out'),
                    ),
                    if (widget.busy) ...[
                      const SizedBox(height: 18),
                      const LinearProgressIndicator(),
                    ],
                    widget.statusMessage,
                  ],
                );
              },
            ),
          );
        },
      ),
    ),
  );
}
