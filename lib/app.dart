import 'package:flutter/material.dart';

import 'core/app_theme.dart';
import 'features/auth/account_service.dart';
import 'features/welcome/welcome_page.dart';

class CampusApp extends StatelessWidget {
  const CampusApp({super.key, this.account = const AccountService()});

  final AccountService account;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'UPSI Campus Navigation',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: WelcomePage(account: account),
    );
  }
}
