import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/app_theme.dart';
import '../../core/meta_footer.dart';
import 'profile_avatar.dart';
import 'profile_service.dart';

class EditProfilePage extends StatefulWidget {
  const EditProfilePage({
    super.key,
    required this.service,
    required this.profile,
  });

  final ProfileService service;
  final ProfileInfo profile;

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.profile.displayName);
  late DateTime? _birthDate = widget.profile.birthDate;
  late CampusAffiliation? _affiliation = widget.profile.affiliation;
  Uint8List? _newAvatar;
  bool _picking = false;
  bool _saving = false;
  String? _error;

  bool get _busy => _picking || _saving;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    setState(() {
      _picking = true;
      _error = null;
    });
    try {
      final file = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 85,
        requestFullMetadata: false,
      );
      if (file == null || !mounted) return;
      // Normalize the image to PNG and avoid uploading photo metadata.
      final codec = await ui.instantiateImageCodec(await file.readAsBytes());
      try {
        final frame = await codec.getNextFrame();
        try {
          final data = await frame.image.toByteData(
            format: ui.ImageByteFormat.png,
          );
          if (data == null ||
              data.lengthInBytes > ProfileService.maxAvatarBytes) {
            throw StateError('Image is too large');
          }
          if (!mounted) return;
          setState(
            () => _newAvatar = data.buffer.asUint8List(
              data.offsetInBytes,
              data.lengthInBytes,
            ),
          );
        } finally {
          frame.image.dispose();
        }
      } finally {
        codec.dispose();
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = 'Could not open this photo. Choose another image.',
        );
      }
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  Future<void> _save() async {
    if (_busy || !_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.service.save(
        _name.text,
        newAvatar: _newAvatar,
        birthDate: _birthDate,
        affiliation: _affiliation,
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (_) {
      if (mounted) {
        setState(
          () => _error =
              'Could not save your profile. Check your connection and try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _chooseBirthDate() async {
    final today = DateUtils.dateOnly(DateTime.now());
    final selected = await showDatePicker(
      context: context,
      initialDate:
          _birthDate ?? DateTime(today.year - 18, today.month, today.day),
      firstDate: DateTime(1900),
      lastDate: today,
      initialEntryMode: DatePickerEntryMode.input,
      helpText: 'Select date of birth',
    );
    if (mounted && selected != null) {
      setState(() => _birthDate = selected);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_saving,
    child: Scaffold(
      appBar: AppBar(title: const Text('Edit profile')),
      backgroundColor: AppTheme.mist,
      bottomNavigationBar: const SafeArea(
        top: false,
        child: MetaFooter(compact: true),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: const [AppTheme.shadow],
                  border: Border.all(color: AppTheme.border),
                ),
                child: Form(
                  key: _form,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: ProfileAvatar(
                          name: widget.profile.displayName,
                          bytes: _newAvatar ?? widget.profile.avatarBytes,
                          url: widget.profile.googleAvatarUrl,
                          size: 108,
                        ),
                      ),
                      TextButton.icon(
                        onPressed: _busy ? null : _pickPhoto,
                        icon: const Icon(Icons.photo_camera_outlined),
                        label: const Text('Change photo'),
                      ),
                      const SizedBox(height: 20),
                      TextFormField(
                        controller: _name,
                        enabled: !_busy,
                        maxLength: 80,
                        textCapitalization: TextCapitalization.words,
                        decoration: const InputDecoration(
                          labelText: 'Display name',
                          prefixIcon: Icon(Icons.person_outline_rounded),
                        ),
                        validator: (value) =>
                            value == null || value.trim().isEmpty
                            ? 'Enter your name'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      InputDecorator(
                        decoration: const InputDecoration(
                          labelText: 'Account email',
                          prefixIcon: Icon(Icons.email_outlined),
                          suffixIcon: Icon(Icons.lock_outline_rounded),
                        ),
                        child: SelectableText(
                          widget.profile.email,
                          style: AppTheme.supporting,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Your account email cannot be edited.',
                        style: AppTheme.supporting,
                      ),
                      const SizedBox(height: 16),
                      InkWell(
                        onTap: _busy ? null : _chooseBirthDate,
                        borderRadius: BorderRadius.circular(16),
                        child: InputDecorator(
                          decoration: InputDecoration(
                            labelText: 'Date of birth',
                            prefixIcon: const Icon(
                              Icons.calendar_today_outlined,
                            ),
                            suffixIcon: _birthDate == null
                                ? const Icon(Icons.expand_more_rounded)
                                : IconButton(
                                    tooltip: 'Clear date of birth',
                                    onPressed: _busy
                                        ? null
                                        : () =>
                                              setState(() => _birthDate = null),
                                    icon: const Icon(Icons.close_rounded),
                                  ),
                          ),
                          child: Text(
                            _birthDate == null
                                ? 'Select date'
                                : MaterialLocalizations.of(
                                    context,
                                  ).formatShortDate(_birthDate!),
                          ),
                        ),
                      ),
                      if (_birthDate != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          'Age: ${ProfileInfo.ageFor(_birthDate, DateTime.now())} years',
                          style: AppTheme.supporting,
                        ),
                      ],
                      const SizedBox(height: 16),
                      DropdownButtonFormField<CampusAffiliation>(
                        initialValue: _affiliation,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Campus status',
                          prefixIcon: Icon(Icons.school_outlined),
                        ),
                        hint: const Text('Select status'),
                        items: [
                          for (final status in CampusAffiliation.values)
                            DropdownMenuItem(
                              value: status,
                              child: Text(status.label),
                            ),
                        ],
                        onChanged: _busy
                            ? null
                            : (status) => setState(() => _affiliation = status),
                      ),
                      const SizedBox(height: 20),
                      FilledButton(
                        onPressed: _busy ? null : _save,
                        child: const Text('Save changes'),
                      ),
                      if (_busy) ...[
                        const SizedBox(height: 16),
                        const LinearProgressIndicator(),
                      ],
                      if (_error != null) ...[
                        const SizedBox(height: 14),
                        Text(
                          _error!,
                          style: TextStyle(color: Colors.red.shade700),
                        ),
                      ],
                    ],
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
