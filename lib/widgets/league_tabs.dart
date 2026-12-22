import 'package:flutter/material.dart';

import '../core/league.dart';
import '../core/theme.dart';

/// 리그 선택 (프리미어리그 | 챔피언스리그 | 라리가)
class LeagueTabs extends StatelessWidget implements PreferredSizeWidget {
  const LeagueTabs({
    super.key,
    this.padding = const EdgeInsets.fromLTRB(16, 0, 16, 10),
  });

  final EdgeInsets padding;

  static const _height = 40.0;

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
          decoration: ShapeDecoration(
            color: AppColors.panel,
            shape: gameShape(cut: 8),
          ),
          child: Row(
            children: [
              for (final l in League.values)
                Expanded(child: _tab(l, l == current)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tab(League league, bool on) => Semantics(
    selected: on,
    button: true,
    child: InkWell(
      onTap: on ? null : () => LeagueState.set(league),
      child: Container(
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 4),
        decoration: ShapeDecoration(
          color: on ? AppColors.accent : Colors.transparent,
          shape: gameShape(cut: 6, side: BorderSide.none),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            league.label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w900,
              color: on ? AppColors.background : AppColors.muted,
            ),
          ),
        ),
      ),
    ),
  );
}
