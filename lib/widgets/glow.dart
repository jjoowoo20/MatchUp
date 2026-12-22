import 'package:flutter/material.dart';

import '../core/app_mode.dart';
import '../core/i18n.dart';
import '../core/theme.dart';

/// 화면 위쪽에서 초록→파랑 빛이 내려와 배경색으로 사라지는 배경
class Glow extends StatelessWidget {
  const Glow({super.key, required this.child, this.strength = 1});

  final Widget child;

  /// 1 = 상단바, 큰 머리말은 더 멀리 번지게
  final double strength;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(gradient: LinearGradient(colors: AppColors.glow)),
    child: DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: [0, 0.55 * strength.clamp(0.4, 1.4), 1],
          colors: [
            AppColors.background.withValues(alpha: 0.12),
            AppColors.background.withValues(alpha: 0.82),
            AppColors.background,
          ],
        ),
      ),
      child: child,
    ),
  );
}

/// 빛 배경이 들어간 상단바
AppBar glowAppBar({
  required String title,
  List<Widget> actions = const [],
  PreferredSizeWidget? bottom,
}) => AppBar(
  title: Text(title),
  toolbarHeight: 68,
  actions: [...actions, const TopActions(), const SizedBox(width: 16)],
  bottom: bottom,
  flexibleSpace: const Glow(child: SizedBox.expand()),
);

/// 동그란 유리 버튼
class GlassButton extends StatelessWidget {
  const GlassButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.size = 40,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final double size;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: tooltip,
    child: Material(
      color: AppColors.glass,
      shape: CircleBorder(side: BorderSide(color: AppColors.glassLine)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox.square(
          dimension: size,
          child: Icon(icon, size: size * 0.5, color: AppColors.ink),
        ),
      ),
    ),
  );
}

/// 화면 오른쪽 위: 라이트/다크 전환 + 언어 전환
class TopActions extends StatelessWidget {
  const TopActions({super.key});

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      GlassButton(
        icon: AppMode.isDark
            ? Icons.light_mode_outlined
            : Icons.dark_mode_outlined,
        tooltip: AppMode.isDark
            ? tr('라이트 모드로', 'Light mode')
            : tr('다크 모드로', 'Dark mode'),
        onTap: AppMode.toggle,
      ),
      const SizedBox(width: 8),
      const LangToggle(),
    ],
  );
}

/// 한국어 / 영어 전환 버튼 (KO | EN)
class LangToggle extends StatelessWidget {
  const LangToggle({super.key});

  @override
  Widget build(BuildContext context) {
    Widget seg(AppLang l, String label) {
      final on = I18n.lang.value == l;
      return Material(
        color: on ? AppColors.accent : Colors.transparent,
        shape: pill(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: on ? null : () => I18n.set(l),
          child: Container(
            height: 32,
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 11),
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: on ? AppColors.onAccent : AppColors.ink,
              ),
            ),
          ),
        ),
      );
    }

    return Tooltip(
      message: tr('언어 변경', 'Change language'),
      child: Container(
        padding: const EdgeInsets.all(3),
        decoration: ShapeDecoration(
          color: AppColors.glass,
          shape: pill(side: BorderSide(color: AppColors.glassLine)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [seg(AppLang.ko, 'KO'), seg(AppLang.en, 'EN')],
        ),
      ),
    );
  }
}
