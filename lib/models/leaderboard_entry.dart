class LeaderboardEntry {
  final String uid;
  final String name;
  final String? photoUrl;
  final String country;
  final int totalSteps;
  final double poundsLost;
  final int rank;
  final bool isCurrentUser;

  const LeaderboardEntry({
    required this.uid,
    required this.name,
    this.photoUrl,
    this.country = '',
    this.totalSteps = 0,
    this.poundsLost = 0.0,
    this.rank = 0,
    this.isCurrentUser = false,
  });

  factory LeaderboardEntry.fromMap(
    Map<String, dynamic> data,
    String uid, {
    int rank = 0,
    bool isCurrentUser = false,
  }) {
    return LeaderboardEntry(
      uid: uid,
      name: (data['name'] as String?) ?? 'Participante',
      photoUrl: data['photoUrl'] as String?,
      country: (data['country'] as String?) ?? '',
      totalSteps: (data['totalSteps'] as int?) ?? 0,
      poundsLost: ((data['poundsLost'] as num?) ?? 0).toDouble(),
      rank: rank,
      isCurrentUser: isCurrentUser,
    );
  }
}
