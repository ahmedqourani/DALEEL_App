import '../../../core/widgets/swap_success_dialog.dart';
import 'package:flutter/services.dart';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_sizes.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../models/listing.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/listings_provider.dart';

class AddListingScreen extends StatefulWidget {
  const AddListingScreen({super.key});

  @override
  State<AddListingScreen> createState() => _AddListingScreenState();
}

class _AddListingScreenState extends State<AddListingScreen> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _description = TextEditingController();
  final _wanted = TextEditingController();
  final _picker = ImagePicker();

  String _category = AppStrings.categoryList.first;
  String _condition = AppStrings.conditionList[1];
  final List<File> _photos = [];

  static const _maxPhotos = 3;

  String get _leftText {
    final left = _maxPhotos - _photos.length;
    if (left <= 0) return 'اكتملت الصور الثلاث';
    if (left == 1) return 'فاضل لك صورة واحدة';
    if (left == 2) return 'فاضل لك صورتين';
    return 'تقدر تضيف حتى 3 صور';
  }

  Future<void> _pickPhoto() async {
    if (_photos.length >= _maxPhotos) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('الحد الأقصى 3 صور، مينفعش ترفع أكتر')),
      );
      return;
    }
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text(AppStrings.addPhotoFromCamera),
              onTap: () => Navigator.pop(context, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text(AppStrings.addPhotoFromGallery),
              onTap: () => Navigator.pop(context, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (source == null) return;
    final room = _maxPhotos - _photos.length;
    if (room <= 0) return;
    final List<XFile> picked;
    if (source == ImageSource.gallery && room > 1) {
      picked = await _picker.pickMultiImage(
        imageQuality: 70,
        maxWidth: 1280,
        limit: room,
      );
    } else {
      final one = await _picker.pickImage(
        source: source,
        imageQuality: 70,
        maxWidth: 1280,
      );
      picked = one == null ? [] : [one];
    }
    if (picked.isNotEmpty) {
      setState(() {
        _photos.addAll(picked.take(room).map((x) => File(x.path)));
      });
      if (picked.length > room && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('الحد الأقصى 3 صور، ضفنا المتاح بس')),
        );
      }
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_photos.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text(AppStrings.addAtLeastOnePhoto)),
      );
      return;
    }
    final auth = context.read<AuthProvider>();
    final listing = Listing(
      id: '',
      ownerId: auth.uid ?? '',
      ownerName: auth.profile?.name ?? '',
      title: _title.text.trim(),
      description: _description.text.trim(),
      category: _category,
      condition: _condition,
      images: const [],
      wantedInReturn: _wanted.text.trim(),
      status: ListingStatus.available,
      createdAt: DateTime.now(),
    );
    final ok = await context.read<ListingsProvider>().createListing(
      listing,
      _photos,
    );
    if (!mounted) return;
    if (ok) {
      HapticFeedback.mediumImpact();
      await showSwapSuccess(
        context,
        title: 'تم الإعلان بنجاح',
        message: 'إعلانك اتنشر وبقى جاهز للتبديل',
      );
      if (!mounted) return;
      Navigator.pop(context);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            context.read<ListingsProvider>().error ??
                AppStrings.somethingWentWrong,
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final busy = context.watch<ListingsProvider>().busy;
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.addListing)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSizes.pagePadding),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(AppStrings.addPhotos, style: text.titleSmall),
              const SizedBox(height: AppSizes.sm),
              SizedBox(
                height: 92,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    ..._photos.map(
                      (f) => Padding(
                        padding: const EdgeInsets.only(right: AppSizes.sm),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.file(
                            f,
                            width: 92,
                            height: 92,
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                    ),
                    InkWell(
                      onTap: _pickPhoto,
                      child: Container(
                        width: 92,
                        height: 92,
                        decoration: BoxDecoration(
                          color: AppColors.primaryLight,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          Icons.add_a_photo_outlined,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSizes.xs),
              Text(
                _leftText,
                style: text.bodySmall?.copyWith(color: AppColors.primary),
              ),
              const SizedBox(height: AppSizes.md),
              AppTextField(
                label: AppStrings.listingTitle,
                controller: _title,
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? AppStrings.fieldRequired
                    : null,
              ),
              const SizedBox(height: AppSizes.md),
              AppTextField(
                label: AppStrings.description,
                controller: _description,
                maxLines: 4,
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? AppStrings.fieldRequired
                    : null,
              ),
              const SizedBox(height: AppSizes.md),

              Text(AppStrings.category, style: text.titleSmall),
              const SizedBox(height: 6),
              DropdownButtonFormField<String>(
                initialValue: _category,
                dropdownColor: Theme.of(context).colorScheme.surface,
                style: text.bodyLarge?.copyWith(
                  color: Theme.of(context).colorScheme.onSurface,
                ),
                borderRadius: BorderRadius.circular(AppSizes.radiusCard),
                elevation: 3,
                icon: Icon(
                  Icons.keyboard_arrow_down,
                  color: Theme.of(context).colorScheme.primary,
                ),
                items: AppStrings.categoryList
                    .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                    .toList(),
                onChanged: (v) => setState(() => _category = v!),
              ),
              const SizedBox(height: AppSizes.md),

              Text(AppStrings.condition, style: text.titleSmall),
              const SizedBox(height: 6),
              Wrap(
                spacing: AppSizes.sm,
                children: AppStrings.conditionList
                    .map(
                      (c) => ChoiceChip(
                        label: Text(c),
                        selected: _condition == c,
                        onSelected: (_) => setState(() => _condition = c),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: AppSizes.md),
              AppTextField(
                label: AppStrings.wantedInReturn,
                hint: AppStrings.wantedHint,
                controller: _wanted,
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? AppStrings.fieldRequired
                    : null,
              ),
              const SizedBox(height: AppSizes.lg),
              PrimaryButton(
                label: AppStrings.publishListing,
                busy: busy,
                onPressed: _submit,
              ),
            ],
          ),
        ),
      ),
    );
  }
}