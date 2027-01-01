import 'dart:io' show File;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:helpster_care/app/theme/spacing.dart';
import 'package:helpster_care/app/theme/theme_extensions.dart';
import 'package:helpster_care/core/services/app_error_formatter.dart';
import 'package:helpster_care/core/services/auth_service.dart';
import 'package:helpster_care/core/services/tenant_context_provider.dart';
import 'package:helpster_care/shared/widgets/data_card.dart';

/// Production Profile screen — works both online (Supabase) and in Offline
/// Workspace, previews picked avatar via System Photo Picker, enforces 48dp
/// touch targets, and never exposes raw exception text.
class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();

  bool _isSaving = false;
  bool _isEditing = false;
  String? _pendingAvatarPath;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadUserData();
    });
  }

  void _loadUserData() {
    final user = ref.read(currentUserProvider);
    final appCtx = ref.read(appContextProvider);
    _nameController.text = user?.fullName ?? appCtx.profileFullName;
    _phoneController.text = user?.profilePhone ?? appCtx.profilePhone;
    _emailController.text = user?.email ?? appCtx.profileEmail;
    _pendingAvatarPath = appCtx.localAvatarPath;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _pickAvatar() async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 85,
      );
      if (picked != null && mounted) {
        setState(() => _pendingAvatarPath = picked.path);
        ref.read(appContextProvider.notifier).updateProfile(
          localAvatarPath: picked.path,
        );
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Profile photo updated locally.'),
            duration: Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppErrorFormatter.toUserMessage(
                e,
                fallback: 'Unable to open photo picker. Check device permissions.',
              ),
            ),
          ),
        );
      }
    }
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _isSaving = true);
    final trimmedName = _nameController.text.trim();
    final trimmedPhone = _phoneController.text.trim();
    final semantic = context.helpsterColors;

    try {
      // Always update local workspace context immediately (offline-first).
      ref.read(appContextProvider.notifier).updateProfile(
        fullName: trimmedName,
        phone: trimmedPhone,
        localAvatarPath: _pendingAvatarPath,
      );

      final authService = ref.read(authServiceProvider);
      final syncedRemotely =
          authService.isBackendReady && authService.currentUser != null;

      if (syncedRemotely) {
        await authService.updateUser(
          UserAttributes(
            data: <String, dynamic>{
              'full_name': trimmedName,
              'phone': trimmedPhone,
            },
          ),
        );
      } else {
        ref.read(appContextProvider.notifier).incrementPendingSync();
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              syncedRemotely
                  ? 'Profile updated and synced.'
                  : 'Profile saved locally (will sync when signed in online).',
            ),
            backgroundColor: semantic.success,
          ),
        );
        setState(() => _isEditing = false);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppErrorFormatter.toUserMessage(
                e,
                fallback: 'Unable to sync profile right now. Saved locally.',
              ),
            ),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.helpsterColors;
    final currentUser = ref.watch(currentUserProvider);
    final appCtx = ref.watch(appContextProvider);

    final displayName = currentUser?.fullName ?? appCtx.profileFullName;
    final displayEmail = currentUser?.email ??
        (appCtx.profileEmail.isNotEmpty ? appCtx.profileEmail : 'Offline Mode');
    final displayPhone = currentUser?.profilePhone ??
        (appCtx.profilePhone.isNotEmpty ? appCtx.profilePhone : 'Not set');
    final avatarPath = _pendingAvatarPath ?? appCtx.localAvatarPath;

    final ImageProvider<Object>? avatarImage =
        (!kIsWeb && avatarPath != null && avatarPath.isNotEmpty)
            ? FileImage(File(avatarPath))
            : null;

    return Scaffold(
      backgroundColor: semantic.canvas,
      appBar: AppBar(
        backgroundColor: semantic.heroStart,
        foregroundColor: Colors.white,
        title: const Text('Staff Profile'),
        centerTitle: false,
        actions: <Widget>[
          if (!_isEditing)
            IconButton(
              icon: const Icon(Icons.edit_outlined),
              tooltip: 'Edit profile',
              onPressed: () {
                _loadUserData();
                setState(() => _isEditing = true);
              },
            )
          else
            TextButton(
              onPressed: () {
                setState(() => _isEditing = false);
                _loadUserData();
              },
              style: TextButton.styleFrom(foregroundColor: Colors.white),
              child: const Text('Cancel'),
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Form(
          key: _formKey,
          child: Column(
            children: <Widget>[
              const SizedBox(height: AppSpacing.md),
              Stack(
                clipBehavior: Clip.none,
                children: <Widget>[
                  CircleAvatar(
                    radius: 54,
                    backgroundColor: semantic.heroMid,
                    backgroundImage: avatarImage,
                    child: avatarImage == null
                        ? Text(
                            _getInitials(displayName),
                            style: const TextStyle(
                              fontSize: 30,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF5EEAD4),
                            ),
                          )
                        : null,
                  ),
                  if (_isEditing)
                    Positioned(
                      bottom: -4,
                      right: -4,
                      child: Material(
                        color: semantic.brandTeal,
                        shape: const CircleBorder(),
                        elevation: 2,
                        child: IconButton(
                          tooltip: 'Change profile photo',
                          icon: const Icon(
                            Icons.camera_alt_rounded,
                            size: 20,
                            color: Colors.white,
                          ),
                          onPressed: _pickAvatar,
                          constraints: const BoxConstraints(
                            minWidth: 48,
                            minHeight: 48,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                displayName,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                alignment: WrapAlignment.center,
                children: <Widget>[
                  Chip(
                    avatar: Icon(
                      Icons.verified_user_outlined,
                      size: 16,
                      color: semantic.brandTeal,
                    ),
                    label: Text(appCtx.activeRoleCode),
                  ),
                  Chip(
                    avatar: Icon(
                      Icons.local_hospital_outlined,
                      size: 16,
                      color: semantic.brandTeal,
                    ),
                    label: Text(appCtx.activeHospital.code),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),

              DataCard(
                children: <Widget>[
                  if (!_isEditing) ...<Widget>[
                    _ProfileField(label: 'Full Name', value: displayName),
                    _ProfileField(label: 'Email', value: displayEmail),
                    _ProfileField(label: 'Phone', value: displayPhone),
                    _ProfileField(
                      label: 'Tenant',
                      value: appCtx.activeTenant.name,
                    ),
                    _ProfileField(
                      label: 'Hospital',
                      value: appCtx.activeHospital.name,
                    ),
                    _ProfileField(
                      label: 'Last Login',
                      value: currentUser?.lastLogin != null
                          ? '${currentUser!.lastLogin!.day}/'
                              '${currentUser.lastLogin!.month}/'
                              '${currentUser.lastLogin!.year}'
                          : 'Offline session',
                    ),
                  ] else ...<Widget>[
                    TextFormField(
                      controller: _nameController,
                      decoration: const InputDecoration(
                        labelText: 'Full Name *',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.person_outlined),
                      ),
                      validator: (v) {
                        if (v == null || v.trim().length < 2) {
                          return 'Enter a valid full name (at least 2 characters)';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    TextFormField(
                      controller: _emailController,
                      decoration: const InputDecoration(
                        labelText: 'Work Email',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.email_outlined),
                        helperText:
                            'Email changes require administrator verification.',
                      ),
                      keyboardType: TextInputType.emailAddress,
                      enabled: false,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    TextFormField(
                      controller: _phoneController,
                      decoration: const InputDecoration(
                        labelText: 'Phone Number',
                        hintText: '+880 1XXX-XXXXXX',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.phone_outlined),
                      ),
                      keyboardType: TextInputType.phone,
                      validator: (v) {
                        final trimmed = v?.trim() ?? '';
                        if (trimmed.isEmpty) return null;
                        if (trimmed.length < 7 || trimmed.length > 20) {
                          return 'Enter a valid phone number';
                        }
                        return null;
                      },
                    ),
                  ],
                ],
              ),

              if (_isEditing) ...<Widget>[
                const SizedBox(height: AppSpacing.lg),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: FilledButton(
                    onPressed: _isSaving ? null : _save,
                    child: _isSaving
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text('Save Changes'),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  String _getInitials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.length >= 2) {
      return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
    }
    return name.isNotEmpty ? name[0].toUpperCase() : '?';
  }
}

class _ProfileField extends StatelessWidget {
  const _ProfileField({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
