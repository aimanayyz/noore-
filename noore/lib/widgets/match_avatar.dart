import 'package:flutter/material.dart';
import '../services/match_service.dart';
import '../theme/app_theme.dart';

/// Match ki unlock hui photo, gold gol frame mein.
class MatchAvatar extends StatefulWidget {
  const MatchAvatar({super.key, required this.photoPath, this.size = 56});
  final String? photoPath;
  final double size;

  @override
  State<MatchAvatar> createState() => _MatchAvatarState();
}

class _MatchAvatarState extends State<MatchAvatar> {
  String? _url;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final u = await MatchService().signedPhoto(widget.photoPath);
      if (mounted) setState(() => _url = u);
    } catch (_) {}
  }

  Widget _placeholder() => Container(
    color: AppColors.blush,
    child: Center(
      child: Icon(Icons.person_outline_rounded,
          size: widget.size * 0.45,
          color: AppColors.dustyRose.withAlpha(200)),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Container(
      width: widget.size,
      height: widget.size,
      padding: EdgeInsets.all(widget.size * 0.05),
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: [Color(0xFFE6CE96), AppColors.gold, Color(0xFF9C7E48)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: ClipOval(
        child: _url == null
            ? _placeholder()
            : Image.network(
          _url!,
          fit: BoxFit.cover,
          width: double.infinity,
          height: double.infinity,
          errorBuilder: (_, __, ___) => _placeholder(),
        ),
      ),
    );
  }
}