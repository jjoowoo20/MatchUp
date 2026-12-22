import 'package:flutter/material.dart';

import '../core/config.dart';
import '../core/i18n.dart';
import '../core/theme.dart';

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
      padding: padding ?? const EdgeInsets.fromLTRB(16, 26, 8, 10),
      child: Row(
        children: [
          // 네온 사선 막대
          Transform(
            transform: Matrix4.skewX(-0.35),
            child: Container(
              width: 5,
              height: 18,
              decoration: BoxDecoration(
                color: AppColors.accent,
                boxShadow: [
                  BoxShadow(
                    color: AppColors.accent.withValues(alpha: 0.6),
                    blurRadius: 8,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w900,
                fontStyle: FontStyle.italic,
                color: AppColors.ink,
              ),
            ),
          ),
          if (actionLabel != null)
            TextButton(
              onPressed: onAction,
              style: TextButton.styleFrom(
                foregroundColor: AppColors.accent,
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

/// 상세 화면 상단의 다크 히어로 헤더 (아래쪽 네온 라인)
class GradientHeader extends StatelessWidget {
  const GradientHeader({
    super.key,
    required this.child,
    this.bottomPadding = 28,
  });

  final Widget child;
  final double bottomPadding;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top + kToolbarHeight;
    return Container(
      decoration: const BoxDecoration(
        gradient: AppColors.headerGradient,
        border: Border(bottom: BorderSide(color: AppColors.accent, width: 2)),
      ),
      padding: EdgeInsets.fromLTRB(20, top, 20, bottomPadding),
      child: DefaultTextStyle.merge(
        style: const TextStyle(color: Colors.white),
        child: child,
      ),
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
        color: Colors.white.withValues(alpha: 0.06),
        shape: gameShape(
          cut: 6,
          side: BorderSide(color: AppColors.accent.withValues(alpha: 0.35)),
        ),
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
            style: const TextStyle(
              color: Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

/// 한국어 / 영어 전환 버튼 (KO | EN)
class LangToggle extends StatelessWidget {
  const LangToggle({super.key});

  @override
  Widget build(BuildContext context) {
    Widget seg(AppLang l, String label) {
      final on = I18n.lang.value == l;
      return InkWell(
        onTap: on ? null : () => I18n.set(l),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
          decoration: ShapeDecoration(
            color: on ? AppColors.accent : Colors.transparent,
            shape: gameShape(cut: 5, side: BorderSide.none),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w900,
              letterSpacing: 0.8,
              color: on ? AppColors.background : AppColors.muted,
            ),
          ),
        ),
      );
    }

    return Tooltip(
      message: tr('언어 변경', 'Change language'),
      child: Container(
        padding: const EdgeInsets.all(2),
        decoration: ShapeDecoration(
          color: AppColors.panel,
          shape: gameShape(cut: 6),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [seg(AppLang.ko, 'KO'), seg(AppLang.en, 'EN')],
        ),
      ),
    );
  }
}
