import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_theme.dart';

class RishtaSegments extends StatelessWidget {
  const RishtaSegments({
    super.key,
    required this.index,
    required this.labels,
    required this.onTap,
    this.badges,
  });
  final int index;
  final List<String> labels;
  final List<int>? badges;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 52,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.blush.withAlpha(170),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.gold.withAlpha(80)),
      ),
      child: LayoutBuilder(
        builder: (context, cons) {
          final w = cons.maxWidth / labels.length;
          return SizedBox(
            height: 44,
            child: Stack(
              children: [
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 380),
                  curve: Curves.easeOutCubic,
                  left: index * w,
                  top: 0,
                  bottom: 0,
                  width: w,
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                          colors: [AppColors.burgundy, AppColors.burgundyDeep]),
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ),
                Row(
                  children: List.generate(labels.length, (i) {
                    final sel = i == index;
                    final badge = (badges != null && i < badges!.length)
                        ? badges![i]
                        : 0;
                    return SizedBox(
                      width: w,
                      height: 44,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          onTap(i);
                        },
                        child: Center(
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              AnimatedDefaultTextStyle(
                                duration: const Duration(milliseconds: 250),
                                style: AppText.body(
                                  13.5,
                                  weight: FontWeight.w800,
                                  color: sel
                                      ? AppColors.ivory
                                      : AppColors.charcoal,
                                ),
                                child: Text(labels[i]),
                              ),
                              if (badge > 0) ...[
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: AppColors.gold,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text('$badge',
                                      style: AppText.body(11,
                                          weight: FontWeight.w800,
                                          color: AppColors.burgundyDeep)),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}