import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../core/theme.dart';
import '../models/team.dart';

/// 구단 엠블럼 (PNG/SVG). 없거나 실패하면 팀 색 원 + 약칭.
class TeamCrest extends StatelessWidget {
  const TeamCrest(this.team, {super.key, this.size = 28});

  final Team team;
  final double size;

  @override
  Widget build(BuildContext context) {
    final fallback = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.teamColor(team.id),
        shape: BoxShape.circle,
      ),
      child: Text(
        team.tla ?? team.shortName.characters.first,
        style: TextStyle(
          color: Colors.white,
          fontSize: size * 0.3,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.3,
        ),
      ),
    );
    final url = team.crest;
    if (url == null || url.isEmpty) return fallback;
    if (url.toLowerCase().endsWith('.svg')) {
      return SvgPicture.network(
        url,
        width: size,
        height: size,
        placeholderBuilder: (_) => fallback,
        errorBuilder: (_, _, _) => fallback,
      );
    }
    return Image.network(
      url,
      width: size,
      height: size,
      // 웹(Chrome): 이미지 서버가 CORS 를 허용하지 않으면 <img> 태그로 대신 표시
      webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
      errorBuilder: (_, _, _) => fallback,
    );
  }
}

/// 사진이 없는 선수용 이니셜 아바타
class InitialAvatar extends StatelessWidget {
  const InitialAvatar({
    super.key,
    required this.name,
    required this.colorSeed,
    this.size = 40,
    this.photoUrl,
  });

  final String name;
  final int colorSeed;
  final double size;
  final String? photoUrl;

  @override
  Widget build(BuildContext context) {
    final initials = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .take(2)
        .map((w) => w.characters.first)
        .join();
    return CircleAvatar(
      radius: size / 2,
      // 불투명하게: 어떤 배경 위에서도 같은 색으로 보이도록
      backgroundColor: Color.alphaBlend(
        AppColors.teamColor(colorSeed).withValues(alpha: 0.15),
        Colors.white,
      ),
      foregroundImage: photoUrl != null
          ? NetworkImage(
              photoUrl!,
              webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
            )
          : null,
      child: Text(
        initials.toUpperCase(),
        style: TextStyle(
          color: AppColors.teamColor(colorSeed),
          fontWeight: FontWeight.w800,
          fontSize: size * 0.34,
        ),
      ),
    );
  }
}
