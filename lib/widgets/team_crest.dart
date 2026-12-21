import 'package:flutter/material.dart';

import '../models/team.dart';

/// 구단 엠블럼. URL이 없거나 로딩 실패(SVG 등)면 약칭으로 대체.
class TeamCrest extends StatelessWidget {
  const TeamCrest(this.team, {super.key, this.size = 28});

  final Team team;
  final double size;

  @override
  Widget build(BuildContext context) {
    final fallback = CircleAvatar(
      radius: size / 2,
      child: Text(
        team.tla ?? team.shortName.substring(0, 1),
        style: TextStyle(fontSize: size * 0.3),
      ),
    );
    final url = team.crest;
    if (url == null || url.endsWith('.svg')) return fallback;
    return Image.network(
      url,
      width: size,
      height: size,
      errorBuilder: (_, _, _) => fallback,
    );
  }
}
