import 'package:flutter/material.dart';

import '../core/app_mode.dart';
import '../core/theme.dart';
import '../models/team.dart';
import 'team_crest.dart';

/// 카드 등급 (랭킹 1~3위는 금/은/동)
enum CardTier { gold, silver, bronze, normal }

CardTier tierForRank(int rank) => switch (rank) {
  1 => CardTier.gold,
  2 => CardTier.silver,
  3 => CardTier.bronze,
  _ => CardTier.normal,
};

/// 등급별 카드 색 (bg 의 마지막 색이 아래 이름칸의 바탕)
({List<Color> bg, Color edge, Color ink}) _tierColors(CardTier t) {
  final dark = AppMode.isDark;
  List<Color> bg(List<int> d, List<int> l) => [
    for (final c in dark ? d : l) Color(c),
  ];
  return switch (t) {
    CardTier.gold => (
      bg: bg(
        const [0xFF6A5114, 0xFF33260B, 0xFF171209],
        const [0xFFFFF6D8, 0xFFFBE39A, 0xFFF3CF6B],
      ),
      edge: AppColors.gold,
      ink: Color(dark ? 0xFFFFE7A3 : 0xFF463300),
    ),
    CardTier.silver => (
      bg: bg(
        const [0xFF475160, 0xFF232A36, 0xFF12171F],
        const [0xFFFFFFFF, 0xFFE3EAF1, 0xFFCAD5E0],
      ),
      edge: AppColors.silver,
      ink: Color(dark ? 0xFFEFF4FA : 0xFF23303C),
    ),
    CardTier.bronze => (
      bg: bg(
        const [0xFF63401F, 0xFF301D10, 0xFF160F09],
        const [0xFFFFF0E2, 0xFFF6CFA8, 0xFFE8B283],
      ),
      edge: AppColors.bronze,
      ink: Color(dark ? 0xFFFFD2AE : 0xFF47280E),
    ),
    CardTier.normal => (
      bg: bg(
        const [0xFF1F5A53, 0xFF14302D, 0xFF0B1514],
        const [0xFFFFFFFF, 0xFFE2F5F1, 0xFFBFE6DE],
      ),
      edge: AppColors.accent,
      ink: AppColors.ink,
    ),
  };
}

/// 축구 게임풍 세로형 선수 카드.
/// 왼쪽 위: 큰 숫자(핵심 기록) + 포지션 + 구단 엠블럼 / 오른쪽: 선수 사진 / 아래: 이름 + 기록 칸
class PlayerCard extends StatelessWidget {
  const PlayerCard({
    super.key,
    required this.name,
    this.displayName,
    required this.position,
    this.team,
    this.dateOfBirth,
    this.photoUrl,
    this.headline,
    this.headlineLabel,
    this.stats = const [],
    this.tier = CardTier.normal,
    this.width = 150,
    this.onTap,
    this.badge,
  });

  final String name;

  /// 화면에 보일 이름 (없으면 [name]). 사진은 [name] 으로 찾는다
  final String? displayName;

  /// GK / DF / MF / FW
  final String position;
  final Team? team;
  final String? dateOfBirth;
  final String? photoUrl;

  /// 왼쪽 위 큰 숫자 (예: 득점 수). 없으면 포지션이 크게 표시됨
  final String? headline;
  final String? headlineLabel;

  /// 아래쪽 작은 기록 칸 (라벨, 값)
  final List<(String, String)> stats;
  final CardTier tier;
  final double width;
  final VoidCallback? onTap;

  /// 오른쪽 위 작은 표시 (예: 순위)
  final Widget? badge;

  @override
  Widget build(BuildContext context) {
    final c = _tierColors(tier);
    final height = width * 1.42;
    final s = width / 150; // 크기 비율
    final posColor = AppColors.position(position);
    final shape = appShape(
      radius: 20 * s,
      side: BorderSide(
        color: c.edge.withValues(alpha: tier == CardTier.normal ? 0.3 : 0.8),
        width: 1.2,
      ),
    );

    return SizedBox(
      width: width,
      height: height,
      child: Material(
        shape: shape,
        clipBehavior: Clip.antiAlias,
        color: Colors.transparent,
        child: Ink(
          decoration: ShapeDecoration(
            shape: shape,
            gradient: LinearGradient(
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
              colors: c.bg,
            ),
          ),
          child: InkWell(
            onTap: onTap,
            child: Stack(
              children: [
                // 배경 사선 하이라이트
                Positioned.fill(
                  child: CustomPaint(painter: _StripePainter(c.edge)),
                ),
                // 선수 사진
                Positioned(
                  right: -4 * s,
                  top: 14 * s,
                  width: width * 0.78,
                  height: height * 0.6,
                  child: PlayerPhoto(
                    name: name,
                    dateOfBirth: dateOfBirth,
                    photoUrl: photoUrl,
                    fit: BoxFit.contain,
                    alignment: Alignment.bottomCenter,
                  ),
                ),
                // 왼쪽 위 숫자/포지션/엠블럼
                Positioned(
                  left: 10 * s,
                  top: 12 * s,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Text(
                        headline ?? position,
                        style: AppText.hud(
                          (headline == null ? 22 : 30) * s,
                          color: c.ink,
                        ),
                      ),
                      if (headlineLabel != null) ...[
                        SizedBox(height: 2 * s),
                        Text(
                          headlineLabel!,
                          style: AppText.caps.copyWith(
                            fontSize: 8 * s,
                            color: c.ink.withValues(alpha: 0.7),
                          ),
                        ),
                      ],
                      if (headline != null) ...[
                        SizedBox(height: 4 * s),
                        Text(
                          position,
                          style: AppText.hud(
                            13 * s,
                            color: posColor,
                            weight: FontWeight.w800,
                          ),
                        ),
                      ],
                      if (team != null) ...[
                        SizedBox(height: 6 * s),
                        TeamCrest(team!, size: 22 * s),
                      ],
                    ],
                  ),
                ),
                if (badge != null)
                  Positioned(right: 8 * s, top: 8 * s, child: badge!),
                // 아래: 이름 + 기록
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: Container(
                    padding: EdgeInsets.fromLTRB(8 * s, 18 * s, 8 * s, 8 * s),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          c.bg.last.withValues(alpha: 0),
                          c.bg.last.withValues(alpha: 0.86),
                          c.bg.last,
                        ],
                      ),
                    ),
                    child: Column(
                      children: [
                        Text(
                          _shortName(displayName ?? name),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: c.ink,
                            fontSize: 13 * s,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        if (stats.isNotEmpty) ...[
                          Container(
                            margin: EdgeInsets.symmetric(vertical: 5 * s),
                            height: 1,
                            color: c.edge.withValues(alpha: 0.4),
                          ),
                          Row(
                            children: [
                              for (final (label, value) in stats)
                                Expanded(
                                  child: Column(
                                    children: [
                                      Text(
                                        value,
                                        maxLines: 1,
                                        style: AppText.hud(
                                          13 * s,
                                          color: c.ink,
                                          weight: FontWeight.w800,
                                        ),
                                      ),
                                      SizedBox(height: 2 * s),
                                      Text(
                                        label,
                                        maxLines: 1,
                                        style: AppText.caps.copyWith(
                                          fontSize: 7.5 * s,
                                          letterSpacing: 0.8,
                                          color: c.ink.withValues(alpha: 0.6),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// "Bukayo Saka" → "B. Saka" (카드 폭이 좁으니까)
  static String _shortName(String full) {
    // 한글 이름은 그대로
    if (RegExp(r'[가-힣]').hasMatch(full)) return full;
    final parts = full.trim().split(RegExp(r'\s+'));
    if (parts.length < 2 || full.length <= 14) return full;
    return '${parts.first.characters.first}. ${parts.sublist(1).join(' ')}';
  }
}

class _StripePainter extends CustomPainter {
  _StripePainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..shader = LinearGradient(
        colors: [color.withValues(alpha: 0.22), color.withValues(alpha: 0)],
      ).createShader(Offset.zero & size);
    final path = Path()
      ..moveTo(size.width * 0.35, 0)
      ..lineTo(size.width * 0.6, 0)
      ..lineTo(size.width * 0.1, size.height)
      ..lineTo(-size.width * 0.15, size.height)
      ..close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_StripePainter old) => old.color != color;
}

/// 순위 등을 표시하는 작은 사선 뱃지
class RankBadge extends StatelessWidget {
  const RankBadge(this.rank, {super.key});
  final int rank;

  @override
  Widget build(BuildContext context) {
    final color = switch (rank) {
      1 => AppColors.gold,
      2 => AppColors.silver,
      3 => AppColors.bronze,
      _ => AppColors.accent,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: ShapeDecoration(color: color, shape: pill()),
      child: Text(
        '$rank',
        style: AppText.hud(12, color: const Color(0xFF101616)),
      ),
    );
  }
}

/// 게이지 바 (선수 기록)
class StatBar extends StatelessWidget {
  const StatBar({
    super.key,
    required this.label,
    required this.value,
    required this.max,
    this.color,
  });

  final String label;
  final int value;
  final int max;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final color = this.color ?? AppColors.accent;
    final ratio = max <= 0 ? 0.0 : (value / max).clamp(0.0, 1.0);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          SizedBox(
            width: 92,
            child: Text(
              label,
              style: TextStyle(color: AppColors.muted, fontSize: 13),
            ),
          ),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: Stack(
                children: [
                  Container(height: 10, color: AppColors.panelHigh),
                  FractionallySizedBox(
                    widthFactor: ratio,
                    child: Container(
                      height: 10,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [color.withValues(alpha: 0.5), color],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(
            width: 56,
            child: Text(
              '$value',
              textAlign: TextAlign.end,
              style: AppText.hud(18, color: color),
            ),
          ),
        ],
      ),
    );
  }
}
