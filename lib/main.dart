import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'app.dart';

void main() {
  LucideIcons.forceCompileTimeTreeShaking();
  runApp(const CampusApp());
}
