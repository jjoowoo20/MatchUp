import 'package:flutter/material.dart';

import '../core/league.dart';
import '../core/theme.dart';

/// 리그 선택. 넓으면 똑같이 나누고, 좁으면(휴대폰) 옆으로 넘긴다.
class LeagueTabs extends StatelessWidget implements PreferredSizeWidget {
  const LeagueTabs({
    super.key,
    this.padding = const EdgeInsets.fromLTRB(16, 0, 16, 10),
  });

  final EdgeInsets padding;

  static const _height = 40.0;
  static const _minTabWidth = 96.0;

  @override
  Size get preferredSize => Size.fromHeight(_height + padding.vertical);

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<League>(
      valueListenable: LeagueState.current,
      builder: (context, current, _) => Padding(
        padding: padding,
        child: Container(
          height: _height,
          padding: const EdgeInsets.all(3),
          clipBehavior: Clip.antiAlias,
          decoration: ShapeDecoration(
            color: AppColors.panel,
            shape: gameShape(cut: 8),
          ),
          child: LayoutBuilder(
            builder: (context, c) =>
                c.maxWidth / League.values.length >= _minTabWidth
                ? Row(
                    children: [
                      for (final l in League.values)
                        Expanded(child: _Tab(l, on: l == current)),
                    ],
                  )
                : SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final l in League.values)
                          SizedBox(
                            width: _minTabWidth,
                            child: _Tab(l, on: l == current),
                          ),
                      ],
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

class _Tab extends StatefulWidget {
  const _Tab(this.league, {required this.on});

  final League league;
  final bool on;

  @override
  State<_Tab> createState() => _TabState();
}

class _TabState extends State<_Tab> {
  @override
  void initState() {
    super.initState();
    _reveal();
  }

  @override
  void didUpdateWidget(_Tab old) {
    super.didUpdateWidget(old);
    if (widget.on && !old.on) _reveal();
  }

  /// 고른 리그가 화면 밖에 있으면 보이게 넘긴다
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
  Widget build(BuildContext context) => Semantics(
    selected: widget.on,
    button: true,
    child: InkWell(
      onTap: widget.on ? null : () => LeagueState.set(widget.league),
      child: Container(
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 4),
        decoration: ShapeDecoration(
          color: widget.on ? AppColors.accent : Colors.transparent,
          shape: gameShape(cut: 6, side: BorderSide.none),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            widget.league.label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w900,
              color: widget.on ? AppColors.background : AppColors.muted,
            ),
          ),
        ),
      ),
    ),
  );
}
