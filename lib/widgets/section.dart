import 'package:flutter/material.dart';

import '../core/app_mode.dart';
import '../core/config.dart';
import '../core/theme.dart';
import 'glow.dart';

/// 섹션 제목 + (선택) 오른쪽 "전체 보기" 버튼
class SectionHeader extends StatelessWidget {
  const SectionHeader(
    this.title, {
    super.key,
    this.actionLabel,
    this.onAction,
    this.padding,
  });

  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding ?? const EdgeInsets.fromLTRB(20, 28, 10, 12),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: AppColors.ink,
              ),
            ),
          ),
          if (actionLabel != null)
            TextButton(
              onPressed: onAction,
              style: TextButton.styleFrom(
                foregroundColor: AppColors.muted,
                visualDensity: VisualDensity.compact,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    actionLabel!,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const Icon(Icons.chevron_right, size: 18),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// 패널 안에 항목들을 구분선으로 나열
class CardList extends StatelessWidget {
  const CardList({
    super.key,
    required this.children,
    this.margin = const EdgeInsets.symmetric(horizontal: 16),
  });

  final List<Widget> children;
  final EdgeInsetsGeometry margin;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: margin,
      child: Card(
        child: Column(
          children: [
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0) const Divider(indent: 16, endIndent: 16),
              children[i],
            ],
          ],
        ),
      ),
    );
  }
}

/// 상세 화면 상단의 머리말 (빛이 내려오는 배경)
class GradientHeader extends StatelessWidget {
  const GradientHeader({
    super.key,
    required this.child,
    this.bottomPadding = 20,
    this.photo,
    this.photoFocus = 0.4,
    this.caption,
  });

  final Widget child;
  final double bottomPadding;

  /// 뒷배경 사진 (없거나 못 받으면 빛 배경만)
  final String? photo;
  final double photoFocus;

  /// 사진 설명과 출처
  final Widget? caption;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top + kToolbarHeight;
    final content = Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(20, top, 20, bottomPadding),
      child: child,
    );
    if (photo == null) return Glow(strength: 1.4, child: content);

    // 사진 → 옅은 초록·파랑 빛 → 아래로 갈수록 배경색
    final bg = AppColors.background;
    return Stack(
      children: [
        const Positioned.fill(child: Glow(strength: 1.4, child: SizedBox())),
        Positioned.fill(
          child: Image.network(
            AppConfig.imageUrl(photo!),
            fit: BoxFit.cover,
            alignment: Alignment(0, photoFocus * 2 - 1),
            frameBuilder: (_, image, frame, _) => AnimatedOpacity(
              opacity: frame == null ? 0 : 1,
              duration: const Duration(milliseconds: 500),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  image,
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          for (final c in AppColors.glow)
                            c.withValues(alpha: 0.28),
                        ],
                      ),
                    ),
                  ),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        stops: const [0, 0.45, 0.8, 1],
                        colors: [
                          bg.withValues(alpha: AppMode.isDark ? 0.3 : 0.42),
                          bg.withValues(alpha: AppMode.isDark ? 0.42 : 0.6),
                          bg.withValues(alpha: 0.82),
                          bg,
                        ],
                      ),
                    ),
                  ),
                  // 사진이 나올 때만 설명도 보인다
                  if (caption != null)
                    Positioned(
                      top: top - kToolbarHeight + 16,
                      right: 64,
                      child: caption!,
                    ),
                ],
              ),
            ),
            errorBuilder: (_, _, _) => const SizedBox(),
          ),
        ),
        content,
      ],
    );
  }
}

/// 정보 칩 (히어로 헤더 위)
class HeaderChip extends StatelessWidget {
  const HeaderChip(
    this.label, {
    super.key,
    this.icon,
    this.image,
    this.leading,
  });
  final String label;
  final IconData? icon;
  final Widget? leading; // 아이콘 대신 (엠블럼 등)
  final String? image; // 아이콘 대신 보일 작은 그림 (국기). 못 받으면 아이콘

  @override
  Widget build(BuildContext context) {
    final mark = icon == null
        ? null
        : Icon(icon, size: 14, color: AppColors.accent);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: ShapeDecoration(
        color: AppColors.glass,
        shape: pill(side: BorderSide(color: AppColors.glassLine)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (leading != null) ...[
            leading!,
            const SizedBox(width: 7),
          ] else if (image != null) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(2),
              child: Image.network(
                AppConfig.imageUrl(image!),
                height: 14,
                errorBuilder: (_, _, _) => mark ?? const SizedBox(),
              ),
            ),
            const SizedBox(width: 7),
          ] else if (mark != null) ...[
            mark,
            const SizedBox(width: 6),
          ],
          Text(
            label,
            style: TextStyle(
              color: AppColors.ink,
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
