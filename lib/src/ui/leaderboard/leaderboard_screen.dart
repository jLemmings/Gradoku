import 'dart:async';
import 'dart:math' as math;

import 'package:gradoku/src/data/leaderboard_repository.dart';
import 'package:gradoku/src/state/leaderboard_controller.dart';
import 'package:gradoku/src/state/sync_controller.dart';
import 'package:gradoku/src/ui/leaderboard/name_dialog.dart';
import 'package:gradoku/src/ui/settings/sign_in.dart';
import 'package:gradoku/src/ui/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

/// The players with the most stars, and the player's own place.
class LeaderboardScreen extends StatefulWidget {
  const new({required this.leaderboard, required this.sync, super.key});

  final LeaderboardController leaderboard;
  final SyncController sync;

  @override
  State<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends State<LeaderboardScreen> {
  static const _maxWidth = 560.0;
  static const _muted = TextStyle(
    fontSize: 15,
    height: 1.45,
    color: AppColors.muted,
  );

  LeaderboardController get _leaderboard => widget.leaderboard;

  @override
  void initState() {
    super.initState();
    unawaited(_leaderboard.load());
  }

  Future<void> _signIn() async {
    await signIn(context, widget.sync);
    if (mounted) await _leaderboard.load();
  }

  Future<void> _chooseName() async {
    final name = await askForName(context, current: _leaderboard.own?.name);
    if (name != null) await _leaderboard.join(name);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      bottom: false,
      child: Column(
        children: [
          SizedBox(
            height: 56,
            child: Row(
              children: [
                const SizedBox(width: 4),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  tooltip: 'Back',
                  icon: const Icon(Icons.arrow_back_rounded),
                ),
                const SizedBox(width: 4),
                const Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Leaderboard',
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 20),
              ],
            ),
          ),
          Expanded(
            child: ListenableBuilder(
              listenable: Listenable.merge([_leaderboard, widget.sync]),
              builder: (context, _) => LayoutBuilder(
                builder: (context, constraints) => RefreshIndicator(
                  onRefresh: _leaderboard.load,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: EdgeInsets.fromLTRB(
                      math.max(16, (constraints.maxWidth - _maxWidth) / 2),
                      8,
                      math.max(16, (constraints.maxWidth - _maxWidth) / 2),
                      MediaQuery.paddingOf(context).bottom + 24,
                    ),
                    children: widget.sync.account == null
                        ? [_signedOut()]
                        : _signedIn(),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _signedOut() {
    final status = widget.sync.status;
    return _card([
      const Text(
        'See how your stars compare with other players. Sign in with Google '
        'to open the leaderboard. You only appear on it if you join.',
        style: _muted,
      ),
      if (status == SyncStatus.signInFailed) ...[
        const SizedBox(height: 12),
        const Text("That didn't work. Check your connection and try again."),
      ],
      const SizedBox(height: 16),
      FilledButton(
        onPressed: status == SyncStatus.working ? null : _signIn,
        child: const Text('Sign in with Google'),
      ),
    ]);
  }

  List<Widget> _signedIn() {
    final players = _leaderboard.players;
    return [
      if (_leaderboard.hasFailed)
        _card([
          const Text("That didn't work. Check your connection and try again."),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: _leaderboard.load,
            child: const Text('Try again'),
          ),
        ]),
      if (players != null) ...[
        if (_leaderboard.own case final own?) _ownCard(own) else _joinCard(),
        if (players.isEmpty)
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'Nobody is on the leaderboard yet. Be the first!',
              style: _muted,
            ),
          ),
        for (final player in players)
          _PlayerRow(
            player: player,
            rank: _leaderboard.rankOf(player),
            isOwn: player.id == _leaderboard.own?.id,
          ),
      ] else if (_leaderboard.isBusy)
        const Padding(
          padding: EdgeInsets.all(48),
          child: Center(child: CircularProgressIndicator()),
        ),
    ];
  }

  Widget _joinCard() => _card([
    const Text(
      'Join with a made-up name to see where you rank.',
      style: _muted,
    ),
    const SizedBox(height: 16),
    FilledButton(
      onPressed: _leaderboard.isBusy ? null : _chooseName,
      child: const Text('Join the leaderboard'),
    ),
  ]);

  Widget _ownCard(LeaderboardEntry own) => _card([
    Text(
      _leaderboard.rank! > LeaderboardController.lowestRank
          ? 'You are below number ${LeaderboardController.lowestRank}'
          : 'You are number ${_leaderboard.rank}',
      style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w600),
    ),
    const SizedBox(height: 4),
    Text('Playing as ${own.name.label}', style: _muted),
    const SizedBox(height: 8),
    Wrap(
      spacing: 8,
      children: [
        TextButton(
          onPressed: _leaderboard.isBusy ? null : _chooseName,
          child: const Text('Change name'),
        ),
        TextButton(
          onPressed: _leaderboard.isBusy ? null : _leaderboard.leave,
          child: const Text('Leave'),
        ),
      ],
    ),
  ]);

  Widget _card(List<Widget> children) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(24),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: children,
        ),
      ),
    ),
  );
}

class _PlayerRow extends StatelessWidget {
  const new({required this.player, required this.rank, required this.isOwn});

  final LeaderboardEntry player;
  final int rank;
  final bool isOwn;

  @override
  Widget build(BuildContext context) {
    final (:stars, :solved) = player.score;
    // With large text, the stars beside it would leave no room for the name.
    final isLarge = MediaQuery.textScalerOf(context).scale(16) > 22;
    final starCount = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.star_rounded, size: 18, color: AppColors.star),
        const SizedBox(width: 4),
        Text(
          '$stars',
          semanticsLabel: '$stars stars',
          style: const TextStyle(fontSize: 16, fontFeatures: numberFeatures),
        ),
      ],
    );
    return MergeSemantics(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: isOwn ? AppColors.raised : null,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 32,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  '$rank',
                  semanticsLabel: 'Number $rank',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    fontFeatures: numberFeatures,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            NameDot(name: player.name, size: 22),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isOwn ? '${player.name.label} (you)' : player.name.label,
                    style: const TextStyle(fontSize: 16),
                  ),
                  Text(
                    solved == 1 ? '1 level' : '$solved levels',
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.muted,
                    ),
                  ),
                  if (isLarge) starCount,
                ],
              ),
            ),
            if (!isLarge) ...[const SizedBox(width: 8), starCount],
          ],
        ),
      ),
    );
  }
}
