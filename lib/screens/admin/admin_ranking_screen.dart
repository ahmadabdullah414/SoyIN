import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:intl/intl.dart';
import '../../models/leaderboard_entry.dart';
import '../../services/firestore_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import '../../widgets/mockup_ui.dart';

class AdminRankingScreen extends StatefulWidget {
  const AdminRankingScreen({super.key});

  @override
  State<AdminRankingScreen> createState() => _AdminRankingScreenState();
}

class _AdminRankingScreenState extends State<AdminRankingScreen> {
  final _fs = FirestoreService();
  final _fmt = NumberFormat('#,###');
  int _scopeIndex = 0;
  int _metricIndex = 0;
  final _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<LeaderboardEntry> _filterAndRerank(List<LeaderboardEntry> entries) {
    var list = _scopeIndex == 0
        ? List<LeaderboardEntry>.from(entries)
        : entries.where((e) => e.country.isNotEmpty).toList();

    if (_metricIndex == 0) {
      list.sort((a, b) => b.totalSteps.compareTo(a.totalSteps));
    } else {
      list.sort((a, b) => b.poundsLost.compareTo(a.poundsLost));
    }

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
        isCurrentUser: false,
      );
    });
  }

  List<LeaderboardEntry> _applySearch(List<LeaderboardEntry> entries) {
    if (_query.isEmpty) return entries;
    final q = _query.toLowerCase();
    return entries.where((e) => e.name.toLowerCase().contains(q)).toList();
  }

  void _showEditDialog(LeaderboardEntry e) {
    final pasosCtrl =
        TextEditingController(text: e.totalSteps.toString());
    final librasCtrl =
        TextEditingController(text: e.poundsLost.toStringAsFixed(1));
    bool saving = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          backgroundColor: AppColors.bgCard,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(
            'Editar — ${e.name}',
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
              fontFamily: 'Manrope',
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _dialogField(
                controller: pasosCtrl,
                label: 'Pasos totales',
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 12),
              _dialogField(
                controller: librasCtrl,
                label: 'Libras perdidas',
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: saving ? null : () => Navigator.pop(ctx),
              child: const Text('Cancelar',
                  style: TextStyle(
                      color: AppColors.textMuted, fontFamily: 'Manrope')),
            ),
            ElevatedButton(
              onPressed: saving
                  ? null
                  : () async {
                      final pasos =
                          int.tryParse(pasosCtrl.text.trim()) ?? e.totalSteps;
                      final libras = double.tryParse(librasCtrl.text.trim()) ??
                          e.poundsLost;
                      setLocal(() => saving = true);
                      try {
                        await _fs.adminUpdateStats(
                          uid: e.uid,
                          totalSteps: pasos,
                          poundsLost: libras,
                        );
                        if (ctx.mounted) Navigator.pop(ctx);
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Actualizado correctamente'),
                              backgroundColor: AppColors.lime,
                            ),
                          );
                        }
                      } catch (err) {
                        setLocal(() => saving = false);
                        if (ctx.mounted) {
                          ScaffoldMessenger.of(ctx).showSnackBar(
                            SnackBar(content: Text('Error: $err')),
                          );
                        }
                      }
                    },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.lime,
                foregroundColor: AppColors.bgDark,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
              ),
              child: saving
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: AppColors.bgDark))
                  : const Text('Guardar',
                      style: TextStyle(
                          fontWeight: FontWeight.w700, fontFamily: 'Manrope')),
            ),
          ],
        ),
      ),
    );
  }

  Widget _dialogField({
    required TextEditingController controller,
    required String label,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(
                fontSize: 12,
                color: AppColors.textMuted,
                fontFamily: 'Manrope')),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          style: const TextStyle(
              color: AppColors.textPrimary, fontFamily: 'Manrope'),
          decoration: InputDecoration(
            filled: true,
            fillColor: AppColors.bgDark,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            border:
                OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: AppColors.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: AppColors.lime, width: 1.5),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final stream = _metricIndex == 0
        ? _fs.watchStepsLeaderboard('')
        : _fs.watchPoundsLeaderboard('');

    return Scaffold(
      backgroundColor: AppColors.bgDark,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header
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
            // Search bar
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: TextField(
                controller: _searchCtrl,
                onChanged: (v) => setState(() => _query = v),
                style: const TextStyle(
                    color: AppColors.textPrimary, fontFamily: 'Manrope'),
                decoration: InputDecoration(
                  hintText: 'Buscar por nombre…',
                  hintStyle: const TextStyle(
                      color: AppColors.textMuted, fontFamily: 'Manrope'),
                  prefixIcon: const Icon(Icons.search_rounded,
                      color: AppColors.textMuted, size: 20),
                  suffixIcon: _query.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear_rounded,
                              color: AppColors.textMuted, size: 18),
                          onPressed: () =>
                              setState(() {
                                _searchCtrl.clear();
                                _query = '';
                              }),
                        )
                      : null,
                  filled: true,
                  fillColor: AppColors.bgCard,
                  contentPadding: const EdgeInsets.symmetric(vertical: 10),
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide:
                          const BorderSide(color: AppColors.border)),
                  enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide:
                          const BorderSide(color: AppColors.border)),
                  focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                          color: AppColors.lime, width: 1.5)),
                ),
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
                  final ranked = _filterAndRerank(raw);
                  final entries = _applySearch(ranked);

                  if (entries.isEmpty) {
                    return const Center(
                      child: Text('No hay participantes.',
                          style: TextStyle(color: AppColors.textSecondary)),
                    );
                  }

                  final isPasos = _metricIndex == 0;
                  String getValue(LeaderboardEntry e) => isPasos
                      ? _fmt.format(e.totalSteps)
                      : e.poundsLost.toStringAsFixed(1);
                  final unit = isPasos ? 'pasos' : 'libras';

                  // If searching, show flat list with edit button
                  if (_query.isNotEmpty) {
                    return ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      itemCount: entries.length,
                      itemBuilder: (_, i) =>
                          _buildRow(entries[i], getValue, unit, true),
                    );
                  }

                  final top3 = entries.take(3).toList();
                  final rest = entries.skip(3).take(20).toList();

                  return ListView(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    children: [
                      _buildPodium(top3, getValue, unit, isPasos),
                      const SizedBox(height: 12),
                      ...rest.map(
                          (e) => _buildRow(e, getValue, unit, false)),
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
    bool isPasos,
  ) {
    if (top.isEmpty) return const SizedBox.shrink();
    final order =
        top.length >= 3 ? [top[1], top[0], top[2]] : top;
    final ranks = top.length >= 3
        ? [2, 1, 3]
        : List.generate(top.length, (i) => i + 1);
    final colors = [AppColors.silver, AppColors.gold, AppColors.bronze];

    return Column(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: List.generate(order.length, (i) {
            final e = order[i];
            final rank = ranks[i];
            final color = colors[i.clamp(0, 2)];
            final isFirst = rank == 1;
            return Expanded(
              child: Padding(
                padding:
                    EdgeInsets.symmetric(horizontal: isFirst ? 4 : 2),
                child: MockupCard(
                  padding: const EdgeInsets.all(10),
                  border: Border.all(
                    color: isFirst ? AppColors.lime : AppColors.border,
                    width: isFirst ? 1.5 : 0.5,
                  ),
                  child: Column(
                    children: [
                      if (isFirst)
                        const Icon(Icons.emoji_events_rounded,
                            color: AppColors.gold, size: 16),
                      if (isFirst) const SizedBox(height: 2),
                      _podiumAvatar(e, rank, color, isFirst),
                      const SizedBox(height: 6),
                      Text(
                        _shortName(e.name),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                          fontFamily: 'Manrope',
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        getValue(e),
                        style: TextStyle(
                          fontSize: isFirst ? 14 : 12,
                          fontWeight: FontWeight.w800,
                          color: isFirst
                              ? (isPasos
                                  ? AppColors.gold
                                  : AppColors.lime)
                              : AppColors.textPrimary,
                          fontFamily: 'Manrope',
                        ),
                      ),
                      Text(
                        unit,
                        style: const TextStyle(
                          fontSize: 9,
                          color: AppColors.textMuted,
                          fontFamily: 'Manrope',
                        ),
                      ),
                      const SizedBox(height: 4),
                      // Edit button for top 3
                      SizedBox(
                        width: double.infinity,
                        height: 28,
                        child: OutlinedButton(
                          onPressed: () => _showEditDialog(e),
                          style: OutlinedButton.styleFrom(
                            padding: EdgeInsets.zero,
                            side: const BorderSide(
                                color: AppColors.lime, width: 1),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8)),
                          ),
                          child: const Text(
                            'Editar',
                            style: TextStyle(
                              fontSize: 11,
                              color: AppColors.lime,
                              fontWeight: FontWeight.w700,
                              fontFamily: 'Manrope',
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        ),
      ],
    );
  }

  Widget _podiumAvatar(
      LeaderboardEntry e, int rank, Color color, bool large) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
                color: rank == 1 ? AppColors.lime : color, width: 2),
          ),
          child: CircleAvatar(
            radius: large ? 26 : 20,
            backgroundColor: AppColors.purpleLight,
            backgroundImage:
                e.photoUrl != null && e.photoUrl!.isNotEmpty
                    ? CachedNetworkImageProvider(e.photoUrl!)
                    : null,
            child: e.photoUrl == null || e.photoUrl!.isEmpty
                ? Text(
                    _getInitials(e.name),
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: large ? 18 : 14,
                    ),
                  )
                : null,
          ),
        ),
        Positioned(
          bottom: -4,
          right: -4,
          child: Container(
            width: 18,
            height: 18,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.bgDark, width: 2),
            ),
            child: Center(
              child: Text(
                '$rank',
                style: const TextStyle(
                  fontSize: 9,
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
    bool searchMode,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.bgCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border, width: 0.5),
      ),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 26,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.authInputBg,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              '#${e.rank}',
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: AppColors.textMuted,
                fontFamily: 'Manrope',
              ),
            ),
          ),
          const SizedBox(width: 8),
          CircleAvatar(
            radius: 17,
            backgroundColor: AppColors.purpleLight,
            backgroundImage: e.photoUrl != null && e.photoUrl!.isNotEmpty
                ? CachedNetworkImageProvider(e.photoUrl!)
                : null,
            child: e.photoUrl == null || e.photoUrl!.isEmpty
                ? Text(
                    _getInitials(e.name),
                    style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 13),
                  )
                : null,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  e.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                    fontFamily: 'Manrope',
                  ),
                ),
                if (searchMode) ...[
                  Text(
                    '${_fmt.format(e.totalSteps)} pasos · ${e.poundsLost.toStringAsFixed(1)} lb',
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textMuted,
                      fontFamily: 'Manrope',
                    ),
                  ),
                ] else if (e.country.isNotEmpty)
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
                  fontSize: 13,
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
          const SizedBox(width: 8),
          GestureDetector(
            onTap: () => _showEditDialog(e),
            child: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                border: Border.all(color: AppColors.lime),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Text(
                'Editar',
                style: TextStyle(
                  fontSize: 11,
                  color: AppColors.lime,
                  fontWeight: FontWeight.w700,
                  fontFamily: 'Manrope',
                ),
              ),
            ),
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
        child:
            ShimmerBox(width: double.infinity, height: 60, borderRadius: 14),
      ),
    );
  }

  String _shortName(String name) {
    final parts = name.trim().split(' ');
    if (parts.length >= 2) return '${parts.first} ${parts.last[0]}.';
    return name;
  }

  String _getInitials(String name) {
    final parts = name.trim().split(' ');
    if (parts.length >= 2) {
      return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
    }
    return name.isNotEmpty ? name[0].toUpperCase() : '?';
  }
}
