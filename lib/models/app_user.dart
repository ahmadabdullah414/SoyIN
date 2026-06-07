import 'package:cloud_firestore/cloud_firestore.dart';

class AppUser {
  final String uid;
  final String name;
  final String email;
  final String? photoUrl;
  final String country;
  final String participantType;
  final int totalSteps;
  final int todaySteps;
  final int dayStreak;
  final int points;
  final double poundsLost;
  final double startWeight;
  final double currentWeight;
  final DateTime createdAt;
  final bool isAdmin;

  const AppUser({
    required this.uid,
    required this.name,
    required this.email,
    this.photoUrl,
    this.country = '',
    this.participantType = 'general',
    this.totalSteps = 0,
    this.todaySteps = 0,
    this.dayStreak = 0,
    this.points = 0,
    this.poundsLost = 0.0,
    this.startWeight = 0.0,
    this.currentWeight = 0.0,
    required this.createdAt,
    this.isAdmin = false,
  });

  factory AppUser.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    return AppUser(
      uid: doc.id,
      name: (data['name'] as String?) ?? '',
      email: (data['email'] as String?) ?? '',
      photoUrl: data['photoUrl'] as String?,
      country: (data['country'] as String?) ?? '',
      participantType: (data['participantType'] as String?) ?? 'general',
      totalSteps: (data['totalSteps'] as int?) ?? 0,
      todaySteps: (data['todaySteps'] as int?) ?? 0,
      dayStreak: (data['dayStreak'] as int?) ?? 0,
      points: (data['points'] as int?) ?? 0,
      poundsLost: ((data['poundsLost'] as num?) ?? 0).toDouble(),
      startWeight: ((data['startWeight'] as num?) ?? 0).toDouble(),
      currentWeight: ((data['currentWeight'] as num?) ?? 0).toDouble(),
      createdAt: data['createdAt'] != null
          ? (data['createdAt'] as Timestamp).toDate()
          : DateTime.now(),
      isAdmin: (data['isAdmin'] as bool?) ?? false,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'name': name,
      'email': email,
      'photoUrl': photoUrl,
      'country': country,
      'participantType': participantType,
      'totalSteps': totalSteps,
      'todaySteps': todaySteps,
      'dayStreak': dayStreak,
      'points': points,
      'poundsLost': poundsLost,
      'startWeight': startWeight,
      'currentWeight': currentWeight,
      'createdAt': Timestamp.fromDate(createdAt),
      'isAdmin': isAdmin,
    };
  }

  AppUser copyWith({
    String? uid,
    String? name,
    String? email,
    String? photoUrl,
    String? country,
    String? participantType,
    int? totalSteps,
    int? todaySteps,
    int? dayStreak,
    int? points,
    double? poundsLost,
    double? startWeight,
    double? currentWeight,
    DateTime? createdAt,
    bool? isAdmin,
  }) {
    return AppUser(
      uid: uid ?? this.uid,
      name: name ?? this.name,
      email: email ?? this.email,
      photoUrl: photoUrl ?? this.photoUrl,
      country: country ?? this.country,
      participantType: participantType ?? this.participantType,
      totalSteps: totalSteps ?? this.totalSteps,
      todaySteps: todaySteps ?? this.todaySteps,
      dayStreak: dayStreak ?? this.dayStreak,
      points: points ?? this.points,
      poundsLost: poundsLost ?? this.poundsLost,
      startWeight: startWeight ?? this.startWeight,
      currentWeight: currentWeight ?? this.currentWeight,
      createdAt: createdAt ?? this.createdAt,
      isAdmin: isAdmin ?? this.isAdmin,
    );
  }
}
