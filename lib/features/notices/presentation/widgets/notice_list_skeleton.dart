import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:notice_board/core/l10n/locale_keys.dart';
import 'package:notice_board/core/theme/app_spacing.dart';

/// Five placeholder rows shown while notices load. The rows pulse gently,
/// unless the system asks for reduced motion.
class NoticeListSkeleton extends StatefulWidget {
  const NoticeListSkeleton({super.key});

  @override
  State<NoticeListSkeleton> createState() => _NoticeListSkeletonState();
}

class _NoticeListSkeletonState extends State<NoticeListSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (reduceMotion) {
      _controller.stop();
      _started = false;
    } else if (!_started) {
      _controller.repeat(reverse: true);
      _started = true;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final fill = Theme.of(context).colorScheme.surfaceContainerHighest;

    return Semantics(
      label: LocaleKeys.a11yLoading.tr(),
      child: ExcludeSemantics(
        child: FadeTransition(
          opacity: Tween<double>(begin: 0.55, end: 1).animate(_controller),
          child: ListView.separated(
            physics: const NeverScrollableScrollPhysics(),
            padding: const EdgeInsets.all(AppSpacing.l),
            itemCount: 5,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.l),
            itemBuilder: (_, _) => _SkeletonRow(fill: fill),
          ),
        ),
      ),
    );
  }
}

class _SkeletonRow extends StatelessWidget {
  const _SkeletonRow({required this.fill});

  final Color fill;

  @override
  Widget build(BuildContext context) {
    Widget bar(double widthFactor, double height) => FractionallySizedBox(
          widthFactor: widthFactor,
          child: Container(
            height: height,
            decoration: BoxDecoration(
              color: fill,
              borderRadius: BorderRadius.circular(AppSpacing.xs),
            ),
          ),
        );

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: AppSpacing.iconBox,
          height: AppSpacing.iconBox,
          decoration: BoxDecoration(
            color: fill,
            borderRadius: BorderRadius.circular(AppSpacing.radiusM),
          ),
        ),
        const SizedBox(width: AppSpacing.m),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: AppSpacing.xs),
              bar(1, AppSpacing.m),
              const SizedBox(height: AppSpacing.s),
              bar(0.45, AppSpacing.s),
            ],
          ),
        ),
      ],
    );
  }
}
