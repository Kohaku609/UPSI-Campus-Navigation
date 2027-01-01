import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../core/app_theme.dart';

class ProfileAvatar extends StatelessWidget {
  const ProfileAvatar({
    super.key,
    required this.name,
    this.bytes,
    this.url,
    this.size = 84,
  });

  final String name;
  final Uint8List? bytes;
  final String? url;
  final double size;

  @override
  Widget build(BuildContext context) {
    final initial = name.trim().isEmpty
        ? '?'
        : name.trim().characters.first.toUpperCase();
    final fallback = Center(
      child: Text(
        initial,
        style: TextStyle(
          fontSize: size * 0.38,
          fontWeight: FontWeight.w600,
          color: AppTheme.blue,
        ),
      ),
    );
    return Semantics(
      label: 'Profile picture',
      image: true,
      child: ClipOval(
        child: ColoredBox(
          color: AppTheme.ice,
          child: SizedBox.square(
            dimension: size,
            child: bytes != null
                ? Image.memory(
                    bytes!,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => fallback,
                  )
                : url != null
                ? Image.network(
                    url!,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => fallback,
                  )
                : fallback,
          ),
        ),
      ),
    );
  }
}
