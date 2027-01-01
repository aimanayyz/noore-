import 'dart:typed_data';
import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../services/profile_service.dart';
import '../theme/app_theme.dart';
import '../widgets/ambient_background.dart';
import '../widgets/motion.dart';
import '../widgets/rishta_button.dart';
import '../widgets/shimmer.dart';
import '../widgets/snack.dart';

class ProfilePhotoScreen extends StatefulWidget {
  const ProfilePhotoScreen({super.key});

  @override
  State<ProfilePhotoScreen> createState() => _ProfilePhotoScreenState();
}

class _ProfilePhotoScreenState extends State<ProfilePhotoScreen> {
  final _service = ProfileService();
  final _picker = ImagePicker();

  Uint8List? _picked;
  String? _url;
  bool _loading = true;
  bool _saving = false;
  bool _blurPreview = false;

  @override
  void initState() {
    super.initState();
    _loadCurrent();
  }

  Future<void> _loadCurrent() async {
    try {
      final p = await _service.fetch();
      final url = await _service.signedPhotoUrl(p?['photo_url']?.toString());
      if (!mounted) return;
      setState(() => _url = url);
    } catch (_) {
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _pick(ImageSource source) async {
    try {
      final x = await _picker.pickImage(
        source: source,
        maxWidth: 1080,
        maxHeight: 1080,
        imageQuality: 85,
      );
      if (x == null) return;
      final bytes = await x.readAsBytes();
      if (!mounted) return;
      setState(() => _picked = bytes);
    } catch (_) {
      if (mounted) {
        showRishtaSnack(context, 'Could not open photo. Please try again.',
            error: true);
      }
    }
  }

  Future<void> _chooseSource() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: AppColors.ivory,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Add a photo', style: AppText.display(30)),
              const SizedBox(height: 14),
              _SourceTile(
                icon: Icons.photo_library_outlined,
                label: 'Choose from gallery',
                onTap: () => Navigator.pop(ctx, ImageSource.gallery),
              ),
              const SizedBox(height: 10),
              _SourceTile(
                icon: Icons.photo_camera_outlined,
                label: 'Take a photo',
                onTap: () => Navigator.pop(ctx, ImageSource.camera),
              ),
            ],
          ),
        ),
      ),
    );
    if (source != null) _pick(source);
  }

  Future<void> _save() async {
    if (_picked == null) return;
    setState(() => _saving = true);
    try {
      await _service.uploadPhoto(_picked!);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on StorageException catch (e) {
      if (mounted) showRishtaSnack(context, e.message, error: true);
    } on PostgrestException catch (e) {
      if (mounted) showRishtaSnack(context, e.message, error: true);
    } on AuthException catch (e) {
      if (mounted) showRishtaSnack(context, e.message, error: true);
    } catch (_) {
      if (mounted) {
        showRishtaSnack(
            context, 'Upload failed. Please check your internet connection and try again.',
            error: true);
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _placeholder() {
    return Stack(
      fit: StackFit.expand,
      children: [
        Shimmer(
          base: AppColors.blush,
          highlight: Colors.white,
          child: Container(color: Colors.white),
        ),
        Center(
          child: Icon(Icons.person_outline_rounded,
              size: 84, color: AppColors.dustyRose.withAlpha(170)),
        ),
      ],
    );
  }

  Widget _avatar() {
    final Widget image;
    if (_picked != null) {
      image = Image.memory(_picked!, fit: BoxFit.cover);
    } else if (_url != null && !_loading) {
      image = Image.network(
        _url!,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => _placeholder(),
        loadingBuilder: (_, child, progress) =>
        progress == null ? child : _placeholder(),
      );
    } else {
      image = _placeholder();
    }
    final hasPhoto = _picked != null || (_url != null && !_loading);

    return GestureDetector(
      onTap: _chooseSource,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: 236,
            height: 236,
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                colors: [Color(0xFFE6CE96), AppColors.gold, Color(0xFF9C7E48)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              boxShadow: [
                BoxShadow(
                  color: AppColors.gold.withAlpha(90),
                  blurRadius: 30,
                  offset: const Offset(0, 14),
                ),
              ],
            ),
            child: ClipOval(
              child: TweenAnimationBuilder<double>(
                tween: Tween(end: (_blurPreview && hasPhoto) ? 16.0 : 0.0),
                duration: const Duration(milliseconds: 500),
                curve: Curves.easeOut,
                builder: (context, s, child) => ImageFiltered(
                  imageFilter: ImageFilter.blur(sigmaX: s + 0.001, sigmaY: s + 0.001),
                  child: child,
                ),
                child: SizedBox.expand(child: image),
              ),
            ),
          ),
          Positioned(
            right: 6,
            bottom: 6,
            child: Container(
              width: 54,
              height: 54,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.burgundy,
                border: Border.all(color: AppColors.ivory, width: 3),
              ),
              child: const Icon(Icons.photo_camera_rounded,
                  size: 22, color: AppColors.goldLight),
            ),
          ),
        ],
      ),
    );
  }

  Widget _seg(String label, bool selected, VoidCallback onTap) {
    return Expanded(
      child: GestureDetector(
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            gradient: selected
                ? const LinearGradient(
                colors: [AppColors.burgundy, AppColors.burgundyDeep])
                : null,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Center(
            child: Text(label,
                style: AppText.body(13.5,
                    weight: FontWeight.w800,
                    color: selected ? AppColors.ivory : AppColors.charcoal)),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasPhoto = _picked != null || (_url != null && !_loading);
    final label = _picked != null
        ? 'Save photo'
        : (hasPhoto ? 'Change photo' : 'Choose a photo');

    return Scaffold(
      body: AmbientBackground(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: () => Navigator.of(context).pop(false),
                      child: Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: Colors.white.withAlpha(200),
                          shape: BoxShape.circle,
                          border:
                          Border.all(color: AppColors.gold.withAlpha(150)),
                        ),
                        child: const Icon(Icons.arrow_back_ios_new_rounded,
                            size: 16, color: AppColors.burgundy),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(24, 20, 24, 12),
                  child: Column(
                    children: [
                      Reveal(
                        delay: const Duration(milliseconds: 100),
                        child: Text('Your photo',
                            textAlign: TextAlign.center,
                            style: AppText.display(42)),
                      ),
                      const SizedBox(height: 8),
                      Reveal(
                        delay: const Duration(milliseconds: 220),
                        child: Text(
                          'Matches see it clearly only after you both like each other.',
                          textAlign: TextAlign.center,
                          style: AppText.body(15,
                              color: AppColors.charcoal.withAlpha(185)),
                        ),
                      ),
                      const SizedBox(height: 30),
                      Reveal(
                        delay: const Duration(milliseconds: 360),
                        child: _avatar(),
                      ),
                      const SizedBox(height: 30),
                      Reveal(
                        delay: const Duration(milliseconds: 500),
                        child: Column(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                color: AppColors.blush.withAlpha(150),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                    color: AppColors.gold.withAlpha(90)),
                              ),
                              child: Row(
                                children: [
                                  _seg('Your view', !_blurPreview,
                                          () => setState(() => _blurPreview = false)),
                                  _seg('Their first look', _blurPreview,
                                          () => setState(() => _blurPreview = true)),
                                ],
                              ),
                            ),
                            const SizedBox(height: 12),
                            AnimatedSwitcher(
                              duration: const Duration(milliseconds: 300),
                              child: Text(
                                _blurPreview
                                    ? 'Until you both like each other, this is all they see.'
                                    : 'This is how your photo looks to you.',
                                key: ValueKey(_blurPreview),
                                textAlign: TextAlign.center,
                                style: AppText.body(12.5,
                                    color:
                                    AppColors.charcoal.withAlpha(160)),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
                child: Column(
                  children: [
                    RishtaButton(
                      label: label,
                      loading: _saving,
                      width: double.infinity,
                      onPressed: _picked != null ? _save : _chooseSource,
                    ),
                    if (!hasPhoto)
                      TextButton(
                        onPressed: () => Navigator.of(context).pop(false),
                        child: Text('Not now',
                            style: AppText.body(14,
                                color: AppColors.dustyRose,
                                weight: FontWeight.w700)),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SourceTile extends StatelessWidget {
  const _SourceTile(
      {required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white.withAlpha(200),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.blush, width: 1.3),
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: const BoxDecoration(
                  shape: BoxShape.circle, color: AppColors.burgundy),
              child: Icon(icon, size: 20, color: AppColors.goldLight),
            ),
            const SizedBox(width: 14),
            Text(label,
                style: AppText.body(15, weight: FontWeight.w700)),
          ],
        ),
      ),
    );
  }
}