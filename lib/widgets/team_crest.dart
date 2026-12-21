import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../core/config.dart';
import '../core/theme.dart';
import '../models/team.dart';

/// 구단 엠블럼 (PNG/SVG, 우리 서버 이미지 프록시 경유). 없거나 실패하면 팀 색 방패 + 약칭.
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
      decoration: ShapeDecoration(
        color: AppColors.teamColor(team.id),
        shape: gameShape(cut: size * 0.25, side: BorderSide.none),
      ),
      child: Text(
        team.tla ?? team.shortName.characters.first,
        style: TextStyle(
          color: Colors.white,
          fontSize: size * 0.3,
          fontWeight: FontWeight.w900,
          fontStyle: FontStyle.italic,
        ),
      ),
    );
    final url = team.crest;
    if (url == null || url.isEmpty) return fallback;
    final src = AppConfig.imageUrl(url);
    if (url.toLowerCase().endsWith('.svg')) {
      return SvgPicture.network(
        src,
        width: size,
        height: size,
        placeholderBuilder: (_) => SizedBox(width: size, height: size),
        errorBuilder: (_, _, _) => fallback,
      );
    }
    return Image.network(
      src,
      width: size,
      height: size,
      fit: BoxFit.contain,
      errorBuilder: (_, _, _) => fallback,
    );
  }
}

/// 선수 사진 (TheSportsDB 컷아웃). photoUrl 이 없으면 이름+생년월일로 서버에서 찾는다.
/// 못 찾으면 [fallback] (기본: 실루엣 아이콘).
class PlayerPhoto extends StatelessWidget {
  const PlayerPhoto({
    super.key,
    required this.name,
    this.dateOfBirth,
    this.photoUrl,
    this.fit = BoxFit.cover,
    this.alignment = Alignment.topCenter,
    this.fallback,
  });

  final String name;
  final String? dateOfBirth;
  final String? photoUrl;
  final BoxFit fit;
  final Alignment alignment;
  final Widget? fallback;

  @override
  Widget build(BuildContext context) {
    final src = photoUrl != null && photoUrl!.isNotEmpty
        ? AppConfig.imageUrl(photoUrl!)
        : AppConfig.playerPhotoUrl(name, dateOfBirth: dateOfBirth);
    final empty =
        fallback ??
        LayoutBuilder(
          builder: (context, c) => Icon(
            Icons.person_rounded,
            size: c.biggest.shortestSide * 0.8,
            color: AppColors.muted.withValues(alpha: 0.35),
          ),
        );
    return Image.network(
      src,
      fit: fit,
      alignment: alignment,
      gaplessPlayback: true,
      // 사진을 찾는 동안(서버가 처음 조회할 때는 조금 걸림)에는 대체 화면
      frameBuilder: (context, child, frame, sync) =>
          frame == null && !sync ? empty : child,
      errorBuilder: (_, _, _) => empty,
    );
  }
}

/// 원형 선수 아바타: 사진 → 없으면 이니셜
class InitialAvatar extends StatelessWidget {
  const InitialAvatar({
    super.key,
    required this.name,
    required this.colorSeed,
    this.size = 40,
    this.photoUrl,
    this.dateOfBirth,
  });

  final String name;
  final int colorSeed;
  final double size;
  final String? photoUrl;
  final String? dateOfBirth;

  @override
  Widget build(BuildContext context) {
    final color = AppColors.teamColor(colorSeed);
    final initials = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .take(2)
        .map((w) => w.characters.first)
        .join();
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.panelHigh, Color.lerp(color, Colors.black, 0.55)!],
        ),
        border: Border.all(color: color.withValues(alpha: 0.6), width: 1.5),
      ),
      child: ClipOval(
        child: PlayerPhoto(
          name: name,
          dateOfBirth: dateOfBirth,
          photoUrl: photoUrl,
          fallback: Center(
            child: Text(
              initials.toUpperCase(),
              style: TextStyle(
                color: AppColors.ink,
                fontWeight: FontWeight.w900,
                fontStyle: FontStyle.italic,
                fontSize: size * 0.34,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
