import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_sizes.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/misc_providers.dart';
import '../../../services/cloudinary_service.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _phone;
  late final TextEditingController _bio;

  File? _photoFile;
  String _photoUrl = '';
  bool _uploading = false;

  @override
  void initState() {
    super.initState();
    final user = context.read<AuthProvider>().profile;
    _name = TextEditingController(text: user?.name ?? '');
    _phone = TextEditingController(text: user?.phone ?? '');
    _bio = TextEditingController(text: user?.bio ?? '');
    _photoUrl = user?.photoUrl ?? '';
  }

  void _toast(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _pickPhoto() async {
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 80,
    );
    if (picked == null) return;
    setState(() {
      _photoFile = File(picked.path);
      _uploading = true;
    });
    try {
      final url = await CloudinaryService().uploadImage(
        _photoFile!,
        folder: 'avatars',
      );
      if (!mounted) return;
      setState(() => _photoUrl = url);
    } catch (_) {
      _toast(AppStrings.photoUploadFailed);
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_uploading) return;
    final uid = context.read<AuthProvider>().uid ?? '';
    await context.read<ProfileProvider>().updateProfile(uid, {
      'name': _name.text.trim(),
      'phone': _phone.text.trim(),
      'bio': _bio.text.trim(),
      'photoUrl': _photoUrl,
    });
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final hasPhoto = _photoFile != null || _photoUrl.isNotEmpty;
    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.editProfile)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSizes.pagePadding),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: InkWell(
                  onTap: _pickPhoto,
                  borderRadius: BorderRadius.circular(52),
                  child: Stack(
                    children: [
                      CircleAvatar(
                        radius: 52,
                        backgroundColor: AppColors.primaryLight,
                        backgroundImage: _photoFile != null
                            ? FileImage(_photoFile!)
                            : (_photoUrl.isNotEmpty
                                      ? CachedNetworkImageProvider(_photoUrl)
                                      : null)
                                  as ImageProvider?,
                        child: hasPhoto
                            ? null
                            : Icon(
                                Icons.person,
                                size: 52,
                                color: AppColors.primary,
                              ),
                      ),
                      Positioned(
                        bottom: 0,
                        left: 0,
                        child: CircleAvatar(
                          radius: 16,
                          backgroundColor: AppColors.primary,
                          child: _uploading
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(
                                  Icons.edit,
                                  size: 16,
                                  color: Colors.white,
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const Center(
                child: Padding(
                  padding: EdgeInsets.only(top: AppSizes.xs),
                  child: Text(AppStrings.changePhoto),
                ),
              ),
              const SizedBox(height: AppSizes.lg),
              AppTextField(
                label: AppStrings.fullName,
                controller: _name,
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? AppStrings.fieldRequired
                    : null,
              ),
              const SizedBox(height: AppSizes.md),
              AppTextField(
                label: AppStrings.phone,
                controller: _phone,
                keyboardType: TextInputType.phone,
              ),
              const SizedBox(height: AppSizes.md),
              AppTextField(
                label: AppStrings.bio,
                controller: _bio,
                maxLines: 3,
              ),
              const SizedBox(height: AppSizes.lg),
              PrimaryButton(
                label: AppStrings.save,
                haptic: true,
                onPressed: _save,
              ),
            ],
          ),
        ),
      ),
    );
  }
}