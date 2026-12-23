import 'package:flutter/material.dart';

import '../../core/i18n.dart';
import '../../core/labels.dart';
import '../../core/player_search.dart';
import '../../core/theme.dart';
import '../../models/player.dart';
import '../../models/team.dart';
import '../../services/football_service.dart';
import '../../widgets/async_view.dart';
import '../../widgets/glow.dart';
import '../../widgets/section.dart';
import '../../widgets/team_crest.dart';
import '../player/player_detail_screen.dart';

/// 상단바의 돋보기 버튼
class PlayerSearchButton extends StatelessWidget {
  const PlayerSearchButton({super.key});

  @override
  Widget build(BuildContext context) => GlassButton(
    icon: Icons.search_rounded,
    tooltip: tr('선수 검색', 'Search players'),
    onTap: () => Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const PlayerSearchScreen())),
  );
}

typedef _Entry = ({Player player, Team team});

/// 선수 검색: 모든 리그의 선수를 한글·영어·초성으로 찾는다
class PlayerSearchScreen extends StatefulWidget {
  const PlayerSearchScreen({super.key, this.service});

  final FootballService? service;

  @override
  State<PlayerSearchScreen> createState() => _PlayerSearchScreenState();
}

class _PlayerSearchScreenState extends State<PlayerSearchScreen> {
  static const _max = 50;

  late final _service = widget.service ?? FootballService();
  late Future<List<_Entry>> _future = _service.getAllPlayers();
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  List<_Entry> _find(List<_Entry> all) {
    final byScore = <int, List<_Entry>>{};
    for (final e in all) {
      final score = matchPlayerName(e.player.name, _text.text);
      if (score != null) (byScore[score] ??= []).add(e);
    }
    return [for (var i = 0; i < 4; i++) ...?byScore[i]].take(_max).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 68,
        titleSpacing: 0,
        flexibleSpace: const Glow(child: SizedBox.expand()),
        title: Padding(
          padding: const EdgeInsets.only(right: 16),
          child: TextField(
            controller: _text,
            autofocus: true,
            textInputAction: TextInputAction.search,
            onChanged: (_) => setState(() {}),
            style: TextStyle(fontSize: 16, color: AppColors.ink),
            decoration: InputDecoration(
              isDense: true,
              hintText: tr('선수 이름 (예: 비니시우스, ㅂㄴㅅ)', 'Player name'),
              hintStyle: TextStyle(color: AppColors.muted),
              prefixIcon: Icon(Icons.search_rounded, color: AppColors.muted),
              suffixIcon: _text.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: tr('지우기', 'Clear'),
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () => setState(_text.clear),
                    ),
            ),
          ),
        ),
      ),
      body: AsyncView<List<_Entry>>(
        future: _future,
        onRetry: () => setState(() => _future = _service.getAllPlayers()),
        builder: (context, all) {
          if (_text.text.trim().isEmpty) {
            return MessageView(
              icon: Icons.person_search_rounded,
              title: tr('선수 이름을 입력해 보세요', 'Type a player name'),
              message: tr(
                '한글, 영어, 초성으로 찾을 수 있어요',
                'Accents and spaces do not matter',
              ),
            );
          }
          final found = _find(all);
          if (found.isEmpty) {
            return MessageView(
              icon: Icons.search_off_rounded,
              title: tr('찾는 선수가 없어요', 'No players found'),
              message: tr('이름을 짧게 치거나 영어로 쳐 보세요', 'Try a shorter name'),
            );
          }
          return ListView(
            padding: const EdgeInsets.symmetric(vertical: 16),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            children: [
              CardList(children: [for (final e in found) _ResultTile(e)]),
            ],
          );
        },
      ),
    );
  }
}

class _ResultTile extends StatelessWidget {
  const _ResultTile(this.entry);
  final _Entry entry;

  @override
  Widget build(BuildContext context) {
    final (:player, :team) = entry;
    final pos = positionLabel(player.position);
    return ListTile(
      onTap: () => PlayerDetailScreen.open(context, player.id),
      leading: InitialAvatar(
        name: player.name,
        colorSeed: team.id,
        dateOfBirth: player.dateOfBirth,
        size: 46,
      ),
      title: Text(
        player.displayName,
        style: const TextStyle(fontWeight: FontWeight.w800),
      ),
      subtitle: Row(
        children: [
          Text(
            pos,
            style: AppText.hud(
              12,
              color: AppColors.position(pos),
              weight: FontWeight.w800,
            ),
          ),
          const SizedBox(width: 8),
          TeamCrest(team, size: 16),
          const SizedBox(width: 6),
          Flexible(
            child: Text(team.shortName, overflow: TextOverflow.ellipsis),
          ),
        ],
      ),
      trailing: Icon(Icons.chevron_right_rounded, color: AppColors.muted),
    );
  }
}
