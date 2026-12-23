import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../models/lineup.dart';
import '../../widgets/team_crest.dart';

/// 축구장 위에 선발 11명을 세운 그림 (위쪽이 공격 방향)
class LineupPitch extends StatelessWidget {
  const LineupPitch(
    this.lineup, {
    super.key,
    required this.onTapPlayer,
    this.ratings = const {},
    this.olderRatings = const {},
  });

  final Lineup lineup;
  final Map<int, double> ratings; // 최근 경기 평점
  final Set<int> olderRatings; // 그 전 경기의 평점인 선수
  final void Function(int playerId) onTapPlayer;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 600),
        child: AspectRatio(
          aspectRatio: 0.82,
          child: Container(
            clipBehavior: Clip.antiAlias,
            decoration: ShapeDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFF0F3B2A), Color(0xFF0A2219)],
              ),
              shape: appShape(
                radius: 24,
                side: BorderSide(
                  color: AppColors.accent.withValues(alpha: 0.4),
                ),
              ),
            ),
            child: CustomPaint(
              painter: _PitchLines(),
              child: LayoutBuilder(builder: _players),
            ),
          ),
        ),
      ),
    );
  }

  Widget _players(BuildContext context, BoxConstraints c) {
    final rows = lineup.rows;
    final widest = rows.fold(1, (m, r) => r.length > m ? r.length : m);
    // 한 줄에 5명이어도 겹치지 않는 크기
    final cell = c.maxWidth / (widest < 4 ? 4 : widest);
    final rowHeight = c.maxHeight / rows.length;
    // 이름표(약 20) 자리를 빼고 줄 높이 안에
    final size = (cell * 0.86).clamp(34.0, (rowHeight - 24).clamp(34.0, 84.0));
    return Column(
      children: [
        for (final row in rows.reversed)
          SizedBox(
            height: rowHeight,
            child: Row(
              children: [
                for (final p in row)
                  Expanded(
                    child: Center(
                      child: _Spot(
                        p,
                        size: size,
                        rating: ratings[p.id],
                        older: olderRatings.contains(p.id),
                        onTap: p.id == null ? null : () => onTapPlayer(p.id!),
                      ),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

class _Spot extends StatelessWidget {
  const _Spot(
    this.player, {
    required this.size,
    this.rating,
    this.older = false,
    this.onTap,
  });

  final LineupPlayer player;
  final double size;
  final double? rating;
  final bool older;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              // 상체 사진이 이름표 위에 서 있는 모양. 사진이 없으면 동그란 이니셜
              SizedBox.square(
                dimension: size,
                child: PlayerPhoto(
                  name: player.name,
                  dateOfBirth: player.dateOfBirth,
                  fit: BoxFit.contain,
                  alignment: Alignment.bottomCenter,
                  fallback: Center(
                    child: InitialAvatar(
                      name: player.name,
                      colorSeed: player.id ?? 0,
                      size: size * 0.8,
                      dateOfBirth: player.dateOfBirth,
                    ),
                  ),
                ),
              ),
              if (player.number != null)
                Positioned(
                  right: -2,
                  bottom: 2,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 5),
                    decoration: ShapeDecoration(
                      color: AppColors.accent,
                      shape: pill(),
                    ),
                    child: Text(
                      '${player.number}',
                      style: AppText.hud(11, color: AppColors.background),
                    ),
                  ),
                ),
            ],
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.6),
              borderRadius: BorderRadius.circular(3),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(
                    player.shortName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (rating != null) ...[
                  const SizedBox(width: 4),
                  _Rating(rating!, older: older),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 평점: 높을수록 초록·파랑, 낮으면 주황·빨강. 최근 경기 것이 아니면 테두리만
class _Rating extends StatelessWidget {
  const _Rating(this.value, {required this.older});
  final double value;
  final bool older;

  Color get _color => switch (value) {
    >= 8 => const Color(0xFF1E88E5),
    >= 7 => const Color(0xFF1E9E5A),
    >= 6 => const Color(0xFFB86E00),
    _ => const Color(0xFFC93440),
  };

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
    decoration: ShapeDecoration(
      color: older ? Colors.transparent : _color,
      shape: StadiumBorder(
        side: older ? BorderSide(color: _color, width: 1.5) : BorderSide.none,
      ),
    ),
    child: Text(
      value.toStringAsFixed(1),
      style: const TextStyle(
        color: Colors.white,
        fontSize: 10,
        fontWeight: FontWeight.w800,
      ),
    ),
  );
}

class _PitchLines extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    final stripe = Paint()..color = Colors.white.withValues(alpha: 0.025);
    for (var i = 0; i < 10; i += 2) {
      canvas.drawRect(
        Rect.fromLTWH(0, s.height * i / 10, s.width, s.height / 10),
        stripe,
      );
    }
    final line = Paint()
      ..color = Colors.white.withValues(alpha: 0.22)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    const m = 12.0;
    final field = Rect.fromLTRB(m, m, s.width - m, s.height - m);
    canvas.drawRect(field, line);
    canvas.drawLine(field.centerLeft, field.centerRight, line);
    canvas.drawCircle(field.center, s.width * 0.14, line);
    for (final top in [true, false]) {
      Rect box(double w, double h) => Rect.fromLTWH(
        s.width / 2 - s.width * w / 2,
        top ? field.top : field.bottom - s.height * h,
        s.width * w,
        s.height * h,
      );
      canvas.drawRect(box(0.52, 0.13), line);
      canvas.drawRect(box(0.24, 0.05), line);
    }
  }

  @override
  bool shouldRepaint(_PitchLines old) => false;
}
