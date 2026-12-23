import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/i18n.dart';
import '../../core/labels.dart';
import '../../core/names_ko.dart';
import '../../core/player_search.dart';
import '../../core/theme.dart';
import '../../models/player.dart';
import '../../models/team.dart';
import '../../services/football_service.dart';
import '../../widgets/async_view.dart';
import '../../widgets/glow.dart';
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

typedef _Entry = ({Player player, Team team, PlayerSearchName key});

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
  late Future<List<_Entry>> _future = _load();
  final _text = TextEditingController();

  // 한 번 받은 명단은 30분 동안 다시 쓴다 (검색을 열 때마다 받지 않게)
  static List<_Entry>? _saved;
  static DateTime _savedAt = DateTime(0);

  Future<List<_Entry>> _load() async {
    final saved = _saved;
    if (widget.service == null &&
        saved != null &&
        DateTime.now().difference(_savedAt).inMinutes < 30) {
      return saved;
    }
    final all = [
      for (final (:player, :team) in await _service.getAllPlayers())
        (player: player, team: team, key: PlayerSearchName(player.name)),
    ];
    if (widget.service == null) {
      _saved = all;
      _savedAt = DateTime.now();
    }
    return all;
  }

  /// 결과를 보여줄 검색어. 친 글자는 바로 보이고, 목록은 잠깐 멈췄을 때만 다시 그린다
  final _query = ValueNotifier('');
  Timer? _pause;

  void _onTyped(String text) {
    _pause?.cancel();
    if (text.trim().isEmpty) {
      _query.value = '';
    } else {
      _pause = Timer(
        const Duration(milliseconds: 180),
        () => _query.value = text,
      );
    }
  }

  void _showNow(String text) {
    _pause?.cancel();
    _query.value = text;
  }

  @override
  void dispose() {
    _pause?.cancel();
    _query.dispose();
    _text.dispose();
    super.dispose();
  }

  List<_Entry> _find(List<_Entry> all, String query) {
    final q = searchKey(query);
    final byScore = <int, List<_Entry>>{};
    for (final e in all) {
      final score = e.key.match(q);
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
        flexibleSpace: const RepaintBoundary(
          child: Glow(child: SizedBox.expand()),
        ),
        title: Padding(
          padding: const EdgeInsets.only(right: 16),
          child: TextField(
            controller: _text,
            autofocus: true,
            textInputAction: TextInputAction.search,
            onChanged: _onTyped,
            onSubmitted: _showNow,
            style: TextStyle(fontSize: 16, color: AppColors.ink),
            decoration: InputDecoration(
              isDense: true,
              hintText: tr('선수 이름 (예: 비니시우스, ㅂㄴㅅ)', 'Player name'),
              hintStyle: TextStyle(color: AppColors.muted),
              prefixIcon: Icon(Icons.search_rounded, color: AppColors.muted),
              suffixIcon: ListenableBuilder(
                listenable: _text,
                builder: (_, button) =>
                    Visibility(visible: _text.text.isNotEmpty, child: button!),
                child: IconButton(
                  tooltip: tr('지우기', 'Clear'),
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () {
                    _text.clear();
                    _showNow('');
                  },
                ),
              ),
            ),
          ),
        ),
      ),
      body: AsyncView<List<_Entry>>(
        future: _future,
        onRetry: () => setState(() => _future = _load()),
        builder: (context, all) => ValueListenableBuilder(
          valueListenable: _query,
          builder: (context, query, _) {
            if (query.trim().isEmpty) {
              return MessageView(
                icon: Icons.person_search_rounded,
                title: tr('선수 이름을 입력해 보세요', 'Type a player name'),
                message: tr(
                  '한글, 영어, 초성으로 찾을 수 있어요',
                  'Accents and spaces do not matter',
                ),
              );
            }
            final found = _find(all, query);
            if (found.isEmpty) {
              return MessageView(
                icon: Icons.search_off_rounded,
                title: tr('찾는 선수가 없어요', 'No players found'),
                message: tr('이름을 짧게 치거나 영어로 쳐 보세요', 'Try a shorter name'),
              );
            }
            // 보이는 줄만 그리고, 보이는 사진만 받는다
            return CustomScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.all(16),
                  sliver: DecoratedSliver(
                    decoration: ShapeDecoration(
                      color: AppColors.panel,
                      shape: appShape(),
                    ),
                    sliver: SliverList.separated(
                      itemCount: found.length,
                      separatorBuilder: (_, _) =>
                          const Divider(indent: 16, endIndent: 16),
                      itemBuilder: (_, i) => Material(
                        key: ValueKey(found[i].player.id),
                        type: MaterialType.transparency,
                        child: _ResultTile(found[i]),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _ResultTile extends StatelessWidget {
  const _ResultTile(this.entry);
  final _Entry entry;

  @override
  Widget build(BuildContext context) {
    final (:player, :team, key: _) = entry;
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
