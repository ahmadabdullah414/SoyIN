import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:intl/intl.dart';
import '../providers/auth_provider.dart';
import '../services/firestore_service.dart';
import '../models/leaderboard_entry.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import '../widgets/mockup_ui.dart';

class LeaderboardScreen extends StatefulWidget {
  const LeaderboardScreen({super.key});

  @override
  State<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends State<LeaderboardScreen> {
  final _fs = FirestoreService();
  final _fmt = NumberFormat('#,###');
  int _scopeIndex = 0;
  int _metricIndex = 0;

  List<LeaderboardEntry> _filterAndRerank(
    List<LeaderboardEntry> entries,
    String userCountry,
  ) {
    // Filter by country (case-insensitive) when in "My Country" scope
    final list = _scopeIndex == 0
        ? List<LeaderboardEntry>.from(entries)
        : entries
            .where((e) =>
                e.country.trim().toLowerCase() ==
                userCountry.trim().toLowerCase())
            .toList();

    // Re-sort by the active metric so ranking is accurate after filtering
    if (_metricIndex == 0) {
      list.sort((a, b) => b.totalSteps.compareTo(a.totalSteps));
    } else {
      list.sort((a, b) => b.poundsLost.compareTo(a.poundsLost));
    }

    // Re-assign ranks starting from 1
    return List.generate(list.length, (i) {
      final e = list[i];
      return LeaderboardEntry(
        uid: e.uid,
        name: e.name,
        photoUrl: e.photoUrl,
        country: e.country,
        totalSteps: e.totalSteps,
        poundsLost: e.poundsLost,
        rank: i + 1,
        isCurrentUser: e.isCurrentUser,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AppAuthProvider>();
    final uid = auth.appUser?.uid ?? '';
    final country = auth.appUser?.country ?? '';

    final stream = _metricIndex == 0
        ? _fs.watchStepsLeaderboard(uid)
        : _fs.watchPoundsLeaderboard(uid);

    return Scaffold(
      backgroundColor: AppColors.bgDark,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 8, 20, 0),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Clasificación en vivo',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                        fontFamily: 'Manrope',
                      ),
                    ),
                  ),
                  LiveBadgeCompact(),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              child: PillToggle(
                labels: const ['Global', 'Mi país'],
                selectedIndex: _scopeIndex,
                onChanged: (i) => setState(() => _scopeIndex = i),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
              child: MetricUnderlineTabs(
                labels: const ['Pasos', 'Libras perdidas'],
                selectedIndex: _metricIndex,
                onChanged: (i) => setState(() => _metricIndex = i),
              ),
            ),
            Expanded(
              child: StreamBuilder<List<LeaderboardEntry>>(
                stream: stream,
                builder: (context, snap) {
                  if (snap.connectionState == ConnectionState.waiting) {
                    return _buildShimmer();
                  }
                  if (snap.hasError) {
                    return ErrorStateWidget(
                      message: 'Error al cargar la clasificación.',
                      onRetry: () => setState(() {}),
                    );
                  }
                  final raw = snap.data ?? [];
                  final entries = _filterAndRerank(raw, country);
                  if (entries.isEmpty) {
                    return const Center(
                      child: Text(
                        'No hay participantes en esta categoría.',
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                    );
                  }
                  final isSteps = _metricIndex == 0;
                  String getValue(LeaderboardEntry e) => isSteps
                      ? _fmt.format(e.totalSteps)
                      : e.poundsLost.toStringAsFixed(1);
                  final unit = isSteps ? 'pasos' : 'libras';

                  final top3 = entries.take(3).toList();
                  final rest = entries.skip(3).take(20).toList();

                  // Find current user — pin at bottom if not already visible
                  final currentUser = entries.firstWhere(
                    (e) => e.isCurrentUser,
                    orElse: () => entries.isEmpty ? entries.first : entries.last,
                  );
                  final userInTop3 = top3.any((e) => e.isCurrentUser);
                  final userInRest = rest.any((e) => e.isCurrentUser);
                  final showPinned =
                      currentUser.isCurrentUser && !userInTop3 && !userInRest;

                  return ListView(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    children: [
                      _buildPodium(top3, getValue, unit, isSteps),
                      const SizedBox(height: 12),
                      ...rest.map((e) => _buildRow(e, getValue, unit, isSteps)),
                      if (showPinned) ...[
                        const SizedBox(height: 4),
                        _buildPinnedUserRow(currentUser, getValue, unit),
                      ],
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPodium(
    List<LeaderboardEntry> top,
    String Function(LeaderboardEntry) getValue,
    String unit,
    bool isSteps,
  ) {
    if (top.isEmpty) return const SizedBox.shrink();
    final order = top.length >= 3 ? [top[1], top[0], top[2]] : top;
    final ranks =
        top.length >= 3 ? [2, 1, 3] : List.generate(top.length, (i) => i + 1);
    final colors = [AppColors.silver, AppColors.gold, AppColors.bronze];

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: List.generate(order.length, (i) {
        final e = order[i];
        final rank = ranks[i];
        final color = colors[i.clamp(0, 2)];
        final isFirst = rank == 1;
        return Expanded(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: isFirst ? 4 : 2),
            child: MockupCard(
              padding: const EdgeInsets.all(12),
              border: Border.all(
                color: isFirst ? AppColors.lime : AppColors.border,
                width: isFirst ? 1.5 : 0.5,
              ),
              child: Column(
                children: [
                  if (isFirst)
                    const Icon(Icons.emoji_events_rounded,
                        color: AppColors.gold, size: 18),
                  if (isFirst) const SizedBox(height: 4),
                  _podiumAvatar(e, rank, color, isFirst),
                  const SizedBox(height: 8),
                  Text(
                    _shortName(e.name),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: e.isCurrentUser
                          ? AppColors.lime
                          : AppColors.textPrimary,
                      fontFamily: 'Manrope',
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    getValue(e),
                    style: TextStyle(
                      fontSize: isFirst ? 16 : 13,
                      fontWeight: FontWeight.w800,
                      color: isFirst
                          ? (isSteps ? AppColors.gold : AppColors.lime)
                          : AppColors.textPrimary,
                      fontFamily: 'Manrope',
                    ),
                  ),
                  Text(
                    unit,
                    style: const TextStyle(
                      fontSize: 10,
                      color: AppColors.textMuted,
                      fontFamily: 'Manrope',
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }),
    );
  }

  String _shortName(String name) {
    final parts = name.trim().split(' ');
    if (parts.length >= 2) {
      return '${parts.first} ${parts.last[0]}.';
    }
    return name;
  }

  String _getInitials(String name) {
    final parts = name.trim().split(' ');
    if (parts.length >= 2) {
      return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
    }
    return name.isNotEmpty ? name[0].toUpperCase() : '?';
  }

  Widget _podiumAvatar(LeaderboardEntry e, int rank, Color color, bool large) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border:
                Border.all(color: rank == 1 ? AppColors.lime : color, width: 2),
          ),
          child: CircleAvatar(
            radius: large ? 28 : 22,
            backgroundColor: AppColors.purpleLight,
            backgroundImage: e.photoUrl != null && e.photoUrl!.isNotEmpty
                ? CachedNetworkImageProvider(e.photoUrl!)
                : null,
            child: e.photoUrl == null || e.photoUrl!.isEmpty
                ? Text(
                    _getInitials(e.name),
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: large ? 20 : 16,
                    ),
                  )
                : null,
          ),
        ),
        Positioned(
          bottom: -4,
          right: -4,
          child: Container(
            width: 20,
            height: 20,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.bgDark, width: 2),
            ),
            child: Center(
              child: Text(
                '$rank',
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  color: AppColors.bgDark,
                  fontFamily: 'Manrope',
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildRow(
    LeaderboardEntry e,
    String Function(LeaderboardEntry) getValue,
    String unit,
    bool isSteps,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: e.isCurrentUser
            ? AppColors.lime.withOpacity(0.06)
            : AppColors.bgCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: e.isCurrentUser ? AppColors.lime : AppColors.border,
          width: e.isCurrentUser ? 1.2 : 0.5,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 28,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.authInputBg,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              '#${e.rank}',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: e.isCurrentUser ? AppColors.lime : AppColors.textMuted,
                fontFamily: 'Manrope',
              ),
            ),
          ),
          const SizedBox(width: 10),
          UserAvatar(photoUrl: e.photoUrl, name: e.name, radius: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  e.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: e.isCurrentUser
                        ? AppColors.lime
                        : AppColors.textPrimary,
                    fontFamily: 'Manrope',
                  ),
                ),
                if (e.country.isNotEmpty)
                  Text(
                    e.country,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textMuted,
                      fontFamily: 'Manrope',
                    ),
                  ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                getValue(e),
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                  fontFamily: 'Manrope',
                ),
              ),
              Text(
                unit,
                style: const TextStyle(
                  fontSize: 10,
                  color: AppColors.textMuted,
                  fontFamily: 'Manrope',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPinnedUserRow(
    LeaderboardEntry e,
    String Function(LeaderboardEntry) getValue,
    String unit,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.lime.withOpacity(0.06),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.lime, width: 1.2),
      ),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 28,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.lime.withOpacity(0.15),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              '#${e.rank}',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.lime,
                fontFamily: 'Manrope',
              ),
            ),
          ),
          const SizedBox(width: 10),
          UserAvatar(photoUrl: e.photoUrl, name: e.name, radius: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  e.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.lime,
                    fontFamily: 'Manrope',
                  ),
                ),
                if (e.country.isNotEmpty)
                  Text(
                    e.country,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textMuted,
                      fontFamily: 'Manrope',
                    ),
                  ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                getValue(e),
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                  fontFamily: 'Manrope',
                ),
              ),
              Text(
                unit,
                style: const TextStyle(
                  fontSize: 10,
                  color: AppColors.textMuted,
                  fontFamily: 'Manrope',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildShimmer() {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: 6,
      itemBuilder: (_, __) => const Padding(
        padding: EdgeInsets.only(bottom: 8),
        child: ShimmerBox(width: double.infinity, height: 60, borderRadius: 14),
      ),
    );
  }
}
