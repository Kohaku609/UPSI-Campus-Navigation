import 'dart:math';
import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../auth/account_service.dart';

enum CampusAffiliation {
  student('Student'),
  lecturer('Lecturer'),
  staff('Staff'),
  visitor('Visitor');

  const CampusAffiliation(this.label);
  final String label;

  static CampusAffiliation? fromValue(String? value) {
    return values.where((status) => status.name == value).firstOrNull;
  }
}

class ProfileInfo {
  const ProfileInfo({
    required this.displayName,
    required this.email,
    this.googleAvatarUrl,
    this.avatarBytes,
    this.birthDate,
    this.affiliation,
  });

  factory ProfileInfo.fromAccount(User user) {
    final metadata = user.userMetadata;
    final providerName = metadata?['full_name'] ?? metadata?['name'];
    final name = providerName is String && providerName.trim().isNotEmpty
        ? providerName.trim()
        : user.email?.split('@').first ?? 'Campus user';
    final photo = metadata?['avatar_url'] ?? metadata?['picture'];
    final uri = photo is String ? Uri.tryParse(photo) : null;
    return ProfileInfo(
      displayName: name.length > 80 ? name.substring(0, 80) : name,
      email: user.email ?? 'Signed in',
      googleAvatarUrl: uri?.scheme == 'https' && uri!.host.isNotEmpty
          ? photo as String
          : null,
    );
  }

  final String displayName;
  final String email;
  final String? googleAvatarUrl;
  final Uint8List? avatarBytes;
  final DateTime? birthDate;
  final CampusAffiliation? affiliation;

  int? ageAt(DateTime today) => ageFor(birthDate, today);

  static int? ageFor(DateTime? birth, DateTime today) {
    if (birth == null) return null;
    var age = today.year - birth.year;
    if (today.month < birth.month ||
        (today.month == birth.month && today.day < birth.day)) {
      age--;
    }
    return age;
  }
}

class ProfileService {
  const ProfileService(this.account, this.userId);

  final AccountService account;
  final String userId;
  static const avatarBucket = 'profile-avatars';
  static const maxAvatarBytes = 2 * 1024 * 1024;

  bool get configured => account.client != null;

  User _currentUser() {
    final user = account.user;
    if (user == null || user.id != userId) {
      throw StateError('Your session has ended');
    }
    return user;
  }

  Future<ProfileInfo> load() async {
    final fallback = ProfileInfo.fromAccount(_currentUser());
    final client = account.client;
    if (client == null) return fallback;
    final row = await client
        .from('profiles')
        .select('display_name, avatar_path, birth_date, affiliation')
        .eq('user_id', userId)
        .maybeSingle();
    Uint8List? photo;
    final path = row?['avatar_path'] as String?;
    if (path != null) {
      try {
        photo = await client.storage.from(avatarBucket).download(path);
      } catch (_) {
        // The account remains usable even if the photo is unavailable.
      }
    }
    _currentUser();
    return ProfileInfo(
      displayName: row?['display_name'] as String? ?? fallback.displayName,
      email: fallback.email,
      googleAvatarUrl: fallback.googleAvatarUrl,
      avatarBytes: photo,
      birthDate: DateTime.tryParse(row?['birth_date'] as String? ?? ''),
      affiliation: CampusAffiliation.fromValue(row?['affiliation'] as String?),
    );
  }

  Future<void> save(
    String name, {
    Uint8List? newAvatar,
    DateTime? birthDate,
    CampusAffiliation? affiliation,
  }) async {
    _currentUser();
    final displayName = name.trim();
    if (displayName.isEmpty || displayName.length > 80) {
      throw ArgumentError('Enter a name between 1 and 80 characters');
    }
    if (newAvatar != null && newAvatar.length > maxAvatarBytes) {
      throw ArgumentError('Choose an image smaller than 2 MB');
    }
    if (birthDate != null &&
        (birthDate.year < 1900 ||
            DateTime(
              birthDate.year,
              birthDate.month,
              birthDate.day,
            ).isAfter(DateTime.now()))) {
      throw ArgumentError('Enter a valid date of birth');
    }
    final client = account.client!;
    final storage = client.storage.from(avatarBucket);
    String? previousPath;
    String? uploadedPath;
    if (newAvatar != null) {
      final previous = await client
          .from('profiles')
          .select('avatar_path')
          .eq('user_id', userId)
          .maybeSingle();
      previousPath = previous?['avatar_path'] as String?;
      uploadedPath =
          '$userId/${DateTime.now().microsecondsSinceEpoch}-${Random.secure().nextInt(1 << 32)}.png';
      _currentUser();
      await storage.uploadBinary(
        uploadedPath,
        newAvatar,
        fileOptions: const FileOptions(contentType: 'image/png'),
      );
    }
    _currentUser();
    try {
      await client.from('profiles').upsert({
        'user_id': userId,
        'display_name': displayName,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
        'avatar_path': ?uploadedPath,
        'birth_date': birthDate?.toIso8601String().split('T').first,
        'affiliation': affiliation?.name,
      });
    } catch (_) {
      // Check the database before deleting an upload whose save may have
      // succeeded even if the client lost its connection.
      if (uploadedPath != null && account.user?.id == userId) {
        try {
          final row = await client
              .from('profiles')
              .select('avatar_path')
              .eq('user_id', userId)
              .maybeSingle();
          if (row?['avatar_path'] != uploadedPath) {
            await storage.remove([uploadedPath]);
          }
        } catch (_) {}
      }
      rethrow;
    }
    if (uploadedPath != null &&
        previousPath != null &&
        previousPath != uploadedPath) {
      try {
        _currentUser();
        await storage.remove([previousPath]);
      } catch (_) {
        // The profile now references the new photo, so cleanup can be retried.
      }
    }
  }
}
