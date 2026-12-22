import 'package:flutter/material.dart';

import '../core/theme.dart';

/// 하단 메뉴 한 칸
typedef MenuItem = ({IconData icon, IconData selected, String label});

/// 화면 아래에 떠 있는 알약 모양 메뉴. 고른 것만 이름이 펼쳐진다.
class BottomMenu extends StatelessWidget {
  const BottomMenu({
    super.key,
    required this.items,
    required this.index,
    required this.onSelect,
  });

  final List<MenuItem> items;
  final int index;
  final void Function(int) onSelect;

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    minimum: const EdgeInsets.only(bottom: 14),
    child: Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(5),
            decoration: ShapeDecoration(
              color: AppColors.panel.withValues(alpha: 0.94),
              shape: pill(side: BorderSide(color: AppColors.line)),
              shadows: const [
                BoxShadow(
                  color: Color(0x40000000),
                  blurRadius: 24,
                  offset: Offset(0, 8),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 4,
              children: [
                for (final (i, item) in items.indexed)
                  _MenuButton(item, on: i == index, onTap: () => onSelect(i)),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class _MenuButton extends StatelessWidget {
  const _MenuButton(this.item, {required this.on, required this.onTap});

  final MenuItem item;
  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = on ? AppColors.onAccent : AppColors.ink;
    return Semantics(
      button: true,
      selected: on,
      child: Tooltip(
        message: item.label,
        child: Material(
          color: on ? AppColors.accent : AppColors.panelHigh,
          shape: pill(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: AnimatedSize(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOut,
              child: SizedBox(
                height: 52,
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: on ? 20 : 14),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        on ? item.selected : item.icon,
                        color: color,
                        size: 24,
                      ),
                      if (on) ...[
                        const SizedBox(width: 8),
                        Text(
                          item.label,
                          style: TextStyle(
                            color: color,
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
