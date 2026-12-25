import 'package:flutter/material.dart';

import '../core/app_mode.dart';
import '../core/config.dart';
import '../core/i18n.dart';
import '../core/theme.dart';
import '../models/hero_photo.dart';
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

/// [CardList] 와 같은 모양이지만 화면에 보이는 줄만 만든다 (긴 목록용, CustomScrollView 안에서)
class SliverCardList extends StatelessWidget {
  const SliverCardList({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
    this.padding = const EdgeInsets.symmetric(horizontal: 16),
  });

  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => SliverPadding(
    padding: padding,
    sliver: DecoratedSliver(
      decoration: ShapeDecoration(color: AppColors.panel, shape: appShape()),
      sliver: SliverList.separated(
        itemCount: itemCount,
        separatorBuilder: (_, _) => const Divider(indent: 16, endIndent: 16),
        itemBuilder: (context, i) => Material(
          type: MaterialType.transparency,
          child: itemBuilder(context, i),
        ),
      ),
    ),
  );
}

/// 상세 화면 상단의 머리말 (빛이 내려오는 배경)
class GradientHeader extends StatelessWidget {
  const GradientHeader({
    super.key,
    required this.child,
    this.bottomPadding = 20,
    this.photo,
  });

  final Widget child;
  final double bottomPadding;

  /// 뒷배경 사진 (없거나 못 받으면 빛 배경만)
  final HeroPhoto? photo;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top + kToolbarHeight;
    final content = Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(20, top, 20, bottomPadding),
      child: child,
    );
    final photo = this.photo;
    if (photo == null) return Glow(strength: 1.4, child: content);

    if (photo.cutout) return _cutout(context, photo, content, top);

    // 사진 → 옅은 초록·파랑 빛 → 아래로 갈수록 배경색
    final bg = AppColors.background;
    return Stack(
      children: [
        const Positioned.fill(child: Glow(strength: 1.4, child: SizedBox())),
        Positioned.fill(
          child: Image.network(
            AppConfig.imageUrl(photo.photo),
            fit: BoxFit.cover,
            alignment: Alignment(0, photo.focus * 2 - 1),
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
                  Positioned(
                    top: top - kToolbarHeight + 16,
                    right: 64,
                    child: _PhotoCaption(photo),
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

/// 배경 없는 세리머니 사진을 오른쪽에 크게 세운 머리말
Widget _cutout(
  BuildContext context,
  HeroPhoto photo,
  Widget content,
  double top,
) {
  final width = MediaQuery.sizeOf(context).width;
  final narrow = width < 600; // 좁으면 이름 뒤로 옅게
  return Stack(
    children: [
      const Positioned.fill(child: Glow(strength: 1.4, child: SizedBox())),
      Positioned(
        top: top - kToolbarHeight + 8,
        bottom: 0,
        right: narrow ? -width * 0.12 : width * 0.16,
        width: narrow ? width * 0.8 : width * 0.42,
        child: Opacity(
          opacity: narrow ? 0.45 : 1,
          child: ShaderMask(
            // 아래쪽은 자연스럽게 사라지게
            shaderCallback: (r) => const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              stops: [0.72, 1],
              colors: [Colors.white, Colors.transparent],
            ).createShader(r),
            blendMode: BlendMode.dstIn,
            child: Image.network(
              AppConfig.imageUrl(photo.photo),
              fit: BoxFit.contain,
              alignment: Alignment.bottomCenter,
              errorBuilder: (_, _, _) => const SizedBox(),
            ),
          ),
        ),
      ),
      content,
      Positioned(
        top: top - kToolbarHeight + 16,
        right: 64,
        child: _PhotoCaption(photo),
      ),
    ],
  );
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

/// 뒷배경 사진이 어떤 순간인지와 사진 출처
class _PhotoCaption extends StatelessWidget {
  const _PhotoCaption(this.photo);
  final HeroPhoto photo;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: BoxConstraints(
      maxWidth: MediaQuery.sizeOf(context).width - 140,
    ),
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: ShapeDecoration(
        color: AppColors.background.withValues(alpha: 0.55),
        shape: appShape(radius: 16, side: BorderSide.none),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            photo.title,
            textAlign: TextAlign.end,
            style: TextStyle(
              color: AppColors.ink,
              fontSize: 13,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            tr('사진 ${photo.credit}', 'Photo ${photo.credit}'),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: AppColors.ink.withValues(alpha: 0.75),
              fontSize: 10,
            ),
          ),
        ],
      ),
    ),
  );
}
