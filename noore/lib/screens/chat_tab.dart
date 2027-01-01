import 'package:flutter/material.dart';

import '../services/match_service.dart';
import '../theme/app_theme.dart';
import '../widgets/match_avatar.dart';
import '../widgets/motion.dart';
import '../widgets/rishta_button.dart';
import 'match_space_screen.dart';

class ChatTab extends StatefulWidget {
  const ChatTab({super.key});

  @override
  State<ChatTab> createState() => _ChatTabState();
}

class _ChatTabState extends State<ChatTab> {
  final _svc = MatchService();
  List<MatchedPerson> _list = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (mounted) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final l = await _svc.myMatches();
      if (!mounted) return;
      setState(() => _list = l);
    } catch (_) {
      if (mounted) {
        setState(() => _error =
        'Could not load your conversations. Check your connection.');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(
          child: CircularProgressIndicator(color: AppColors.gold));
    }
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(32, 0, 32, 90),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Could not load', style: AppText.display(34)),
              const SizedBox(height: 8),
              Text(_error!,
                  textAlign: TextAlign.center, style: AppText.body(14.5)),
              const SizedBox(height: 20),
              RishtaButton(
                  label: 'Try again', width: 180, height: 50, onPressed: _load),
            ],
          ),
        ),
      );
    }
    return RefreshIndicator(
      color: AppColors.burgundy,
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(22, 18, 22, 130),
        children: [
          Reveal(
            delay: const Duration(milliseconds: 40),
            child: Text('Conversations', style: AppText.display(42)),
          ),
          const SizedBox(height: 6),
          Reveal(
            delay: const Duration(milliseconds: 140),
            child: Text('Open a space to answer together, or to talk.',
                style: AppText.body(14,
                    color: AppColors.charcoal.withAlpha(175))),
          ),
          const SizedBox(height: 20),
          if (_list.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 40),
              child: Column(
                children: [
                  Container(
                    width: 68,
                    height: 68,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                          colors: [Color(0xFFE6CE96), AppColors.gold]),
                    ),
                    child: const Icon(Icons.forum_outlined,
                        size: 30, color: AppColors.burgundyDeep),
                  ),
                  const SizedBox(height: 16),
                  Text('No conversations yet', style: AppText.display(30)),
                  const SizedBox(height: 6),
                  Text('Conversations begin once two people match.',
                      textAlign: TextAlign.center,
                      style: AppText.body(14,
                          color: AppColors.charcoal.withAlpha(175))),
                ],
              ),
            ),
          for (var i = 0; i < _list.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Reveal(
                delay: Duration(milliseconds: 200 + i * 90),
                child: GestureDetector(
                  onTap: () => Navigator.of(context).push(
                    rishtaRoute(MatchSpaceScreen(
                        person: _list[i], startOnChat: true)),
                  ),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white.withAlpha(200),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                          color: AppColors.gold.withAlpha(120), width: 1.2),
                    ),
                    child: Row(
                      children: [
                        MatchAvatar(photoPath: _list[i].photoPath, size: 58),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('${_list[i].firstName}, ${_list[i].age}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppText.display(26)),
                              Text(_list[i].profession,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppText.body(12.5,
                                      color: AppColors.charcoal
                                          .withAlpha(165))),
                            ],
                          ),
                        ),
                        const Icon(Icons.arrow_forward_ios_rounded,
                            size: 16, color: AppColors.dustyRose),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}