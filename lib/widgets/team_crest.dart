import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../core/app_mode.dart';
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
        shape: const CircleBorder(),
      ),
      child: Text(
        team.tla ?? team.shortName.characters.first,
        style: TextStyle(
          color: Colors.white,
          fontSize: size * 0.3,
          fontWeight: FontWeight.w900,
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
      // 유벤투스 로고는 검은색뿐이라 어두운 배경에서 안 보인다 → 흰색으로
      color: AppMode.isDark && url.endsWith('/109.png') ? Colors.white : null,
      errorBuilder: (_, _, _) => fallback,
    );
  }
}

/// 선수 사진 (TheSportsDB 컷아웃). photoUrl 이 없으면 이름+생년월일로 서버에서 찾는다.
/// 못 찾으면 [fallback] (기본: 실루엣 아이콘).
/// 서버가 아직 찾는 중이면 404 가 오므로, 화면에 있는 동안 몇 번 더 물어본다.
class PlayerPhoto extends StatefulWidget {
  const PlayerPhoto({
    super.key,
    required this.name,
    this.dateOfBirth,
    this.photoUrl,
    this.fit = BoxFit.cover,
    this.alignment = Alignment.topCenter,
    this.fallback,
    this.small = false,
  });

  final String name;
  final String? dateOfBirth;
  final String? photoUrl;

  /// 목록의 동그란 사진처럼 작게 보일 때: 훨씬 가벼운 사진을 받는다
  final bool small;
  final BoxFit fit;
  final Alignment alignment;
  final Widget? fallback;

  String get src => photoUrl != null && photoUrl!.isNotEmpty
      ? AppConfig.imageUrl(photoUrl!, width: _width)
      : AppConfig.playerPhotoUrl(name, dateOfBirth: dateOfBirth, width: _width);
  int get _width => small ? 160 : 512;

  @override
  State<PlayerPhoto> createState() => _PlayerPhotoState();
}

class _PlayerPhotoState extends State<PlayerPhoto> {
  static const _retrySeconds = [8, 15, 30, 60, 60, 120];
  int _attempt = 0;
  Timer? _retry;

  @override
  void didUpdateWidget(PlayerPhoto old) {
    super.didUpdateWidget(old);
    if (old.src != widget.src) {
      _retry?.cancel();
      _retry = null;
      _attempt = 0;
    }
  }

  @override
  void dispose() {
    _retry?.cancel();
    super.dispose();
  }

  void _scheduleRetry() {
    if (_retry != null || _attempt >= _retrySeconds.length) return;
    _retry = Timer(Duration(seconds: _retrySeconds[_attempt]), () {
      _retry = null;
      if (mounted) setState(() => _attempt++);
    });
  }

  @override
  Widget build(BuildContext context) {
    final src = widget.src;
    final empty =
        widget.fallback ??
        LayoutBuilder(
          builder: (context, c) => Icon(
            Icons.person_rounded,
            size: c.biggest.shortestSide * 0.8,
            color: AppColors.muted.withValues(alpha: 0.35),
          ),
        );
    return Image.network(
      src,
      key: ValueKey('$src#$_attempt'), // 다시 물어볼 때 새로 받도록
      fit: widget.fit,
      alignment: widget.alignment,
      gaplessPlayback: true,
      // 사진을 찾는 동안(서버가 처음 조회할 때는 조금 걸림)에는 대체 화면
      frameBuilder: (context, child, frame, sync) =>
          frame == null && !sync ? empty : child,
      errorBuilder: (_, _, _) {
        _scheduleRetry();
        return empty;
      },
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
          small: size <= 64,
          fallback: Center(
            child: Text(
              initials.toUpperCase(),
              style: TextStyle(
                color: AppColors.ink,
                fontWeight: FontWeight.w900,
                fontSize: size * 0.34,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
