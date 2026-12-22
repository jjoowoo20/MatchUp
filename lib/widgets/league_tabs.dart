import 'package:flutter/material.dart';

import '../core/config.dart';
import '../core/league.dart';
import '../core/theme.dart';

/// 리그 선택 (일정·순위·선수 화면): 로고 + 이름이 든 알약. 좁으면 옆으로 넘긴다.
class LeagueTabs extends StatelessWidget implements PreferredSizeWidget {
  const LeagueTabs({super.key});

  static const _height = 44.0;
  static const _padding = EdgeInsets.fromLTRB(16, 2, 16, 12);

  @override
  Size get preferredSize => Size.fromHeight(_height + _padding.vertical);

  @override
  Widget build(BuildContext context) => _LeagueRow(
    height: preferredSize.height,
    padding: _padding,
    gap: 8,
    builder: (l, on) => Material(
      color: on ? AppColors.accent : AppColors.glass,
      shape: pill(
        side: BorderSide(color: on ? AppColors.accent : AppColors.glassLine),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: on ? null : () => LeagueState.set(l),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(6, 0, 16, 0),
          child: Row(
            children: [
              LeagueLogo(l, size: 32),
              const SizedBox(width: 8),
              Text(
                l.label,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: on ? AppColors.onAccent : AppColors.ink,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// 리그 선택 (홈): 큰 동그라미 로고 아래 이름
class LeagueCircles extends StatelessWidget {
  const LeagueCircles({super.key});

  static const _size = 64.0;

  @override
  Widget build(BuildContext context) => _LeagueRow(
    height: _size + 34,
    padding: const EdgeInsets.symmetric(horizontal: 16),
    gap: 6,
    builder: (l, on) => InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: on ? null : () => LeagueState.set(l),
      child: SizedBox(
        width: _size + 20,
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(4),
              decoration: ShapeDecoration(
                color: AppColors.glass,
                shape: CircleBorder(
                  side: BorderSide(
                    color: on ? AppColors.accent : AppColors.glassLine,
                    width: on ? 2.5 : 1,
                  ),
                ),
              ),
              child: LeagueLogo(l, size: _size - 8),
            ),
            const SizedBox(height: 8),
            FittedBox(
              child: Text(
                l.label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: on ? FontWeight.w800 : FontWeight.w500,
                  color: on ? AppColors.accent : AppColors.ink,
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// 리그 심벌. 공식 로고에서 글자를 뺀 그림 부분만 동그랗게 보여준다.
class LeagueLogo extends StatelessWidget {
  const LeagueLogo(this.league, {super.key, required this.size});

  final League league;
  final double size;

  @override
  Widget build(BuildContext context) {
    final (:url, :zoom, :focus, :bg) = league.logo;
    return Container(
      width: size,
      height: size,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(shape: BoxShape.circle, color: bg),
      child: Transform.scale(
        scale: zoom,
        alignment: focus,
        child: Image.network(
          AppConfig.imageUrl(url),
          fit: BoxFit.contain,
          errorBuilder: (_, _, _) => Icon(
            Icons.sports_soccer,
            size: size * 0.6,
            color: bg.computeLuminance() < 0.5
                ? Colors.white
                : const Color(0xFF14284B),
          ),
        ),
      ),
    );
  }
}

/// 옆으로 넘기는 리그 줄. 고른 리그가 화면 밖이면 보이게 넘긴다.
class _LeagueRow extends StatelessWidget {
  const _LeagueRow({
    required this.height,
    required this.padding,
    required this.gap,
    required this.builder,
  });

  final double height;
  final EdgeInsets padding;
  final double gap;
  final Widget Function(League league, bool on) builder;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<League>(
    valueListenable: LeagueState.current,
    builder: (context, current, _) => SizedBox(
      height: height,
      width: double.infinity,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: padding,
        child: Row(
          spacing: gap,
          children: [
            for (final l in League.values)
              _Reveal(
                on: l == current,
                child: Semantics(
                  selected: l == current,
                  button: true,
                  child: builder(l, l == current),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}

class _Reveal extends StatefulWidget {
  const _Reveal({required this.on, required this.child});

  final bool on;
  final Widget child;

  @override
  State<_Reveal> createState() => _RevealState();
}

class _RevealState extends State<_Reveal> {
  @override
  void initState() {
    super.initState();
    _reveal();
  }

  @override
  void didUpdateWidget(_Reveal old) {
    super.didUpdateWidget(old);
    if (widget.on && !old.on) _reveal();
  }

  void _reveal() {
    if (!widget.on) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final scroll = Scrollable.maybeOf(context, axis: Axis.horizontal);
      final box = context.findRenderObject();
      if (scroll != null && box != null) {
        scroll.position.ensureVisible(box, alignment: 0.5);
      }
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
