import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../models/app_user.dart';
import '../models/leaderboard_entry.dart';

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  CollectionReference get _users => _db.collection('users');
  CollectionReference get _admins => _db.collection('admins');
  CollectionReference get _announcements => _db.collection('announcements');

  // ── User CRUD ─────────────────────────────────────────────────

  Future<void> createUser(AppUser user) async {
    try {
      await _users.doc(user.uid).set(user.toFirestore());
    } on FirebaseException catch (e) {
      debugPrint('createUser error: $e');
      throw _mapError(e);
    }
  }

  Future<AppUser?> getUser(String uid) async {
    try {
      final doc = await _users.doc(uid).get();
      if (!doc.exists) return null;
      return AppUser.fromFirestore(doc);
    } on FirebaseException catch (e) {
      debugPrint('getUser error: $e');
      throw _mapError(e);
    }
  }

  Stream<AppUser?> watchUser(String uid) {
    return _users.doc(uid).snapshots().map((doc) {
      if (!doc.exists) return null;
      return AppUser.fromFirestore(doc);
    });
  }

  Future<void> updateUser(String uid, Map<String, dynamic> data) async {
    try {
      await _users.doc(uid).update(data);
    } on FirebaseException catch (e) {
      debugPrint('updateUser error: $e');
      throw _mapError(e);
    }
  }

  Future<bool> userExists(String uid) async {
    final doc = await _users.doc(uid).get();
    return doc.exists;
  }

  // ── Admin ─────────────────────────────────────────────────────

  Future<bool> isAdmin(String uid) async {
    try {
      // Force a fresh server read — never trust the offline cache for auth decisions.
      final doc = await _admins
          .doc(uid)
          .get(const GetOptions(source: Source.server));
      return doc.exists;
    } catch (_) {
      // Server unreachable — fall back to cache so offline still works.
      try {
        final doc = await _admins
            .doc(uid)
            .get(const GetOptions(source: Source.cache));
        return doc.exists;
      } catch (_) {
        return false;
      }
    }
  }

  /// Stream of all users ordered by createdAt (newest first).
  Stream<List<AppUser>> watchAllUsers() {
    return _users
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map((d) => AppUser.fromFirestore(d)).toList());
  }

  /// Admin: overwrite totalSteps and poundsLost for a participant.
  Future<void> adminUpdateStats({
    required String uid,
    required int totalSteps,
    required double poundsLost,
  }) async {
    try {
      await _users.doc(uid).update({
        'totalSteps': totalSteps,
        'points': totalSteps,
        'poundsLost': poundsLost,
      });
    } on FirebaseException catch (e) {
      debugPrint('adminUpdateStats error: $e');
      throw _mapError(e);
    }
  }

  // ── Steps / Progress ──────────────────────────────────────────

  Future<void> syncSteps(String uid, int todaySteps, int totalSteps) async {
    try {
      final today = _todayKey();
      await Future.wait([
        _users.doc(uid).update({
          'todaySteps': todaySteps,
          'totalSteps': totalSteps,
          'points': totalSteps,
        }),
        _users.doc(uid).collection('daily').doc(today).set({
          'steps': todaySteps,
          'date': today,
          'timestamp': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true)),
      ]);
    } on FirebaseException catch (e) {
      debugPrint('syncSteps error: $e');
      throw _mapError(e);
    }
  }

  Future<List<Map<String, dynamic>>> getMonthlySteps(String uid) async {
    try {
      final days = List.generate(30, (i) {
        final d = DateTime.now().subtract(Duration(days: 29 - i));
        return _dateKey(d);
      });
      final snapshots = await Future.wait(
        days.map((d) => _users.doc(uid).collection('daily').doc(d).get()),
      );
      return List.generate(30, (i) {
        final snap = snapshots[i];
        return {
          'date': days[i],
          'steps': snap.exists ? (snap.data()?['steps'] as int? ?? 0) : 0,
        };
      });
    } catch (e) {
      debugPrint('getMonthlySteps error: $e');
      return List.generate(30, (i) {
        final d = DateTime.now().subtract(Duration(days: 29 - i));
        return {'date': _dateKey(d), 'steps': 0};
      });
    }
  }

  Future<List<Map<String, dynamic>>> getWeeklySteps(String uid) async {
    try {
      final days = List.generate(7, (i) {
        final d = DateTime.now().subtract(Duration(days: 6 - i));
        return _dateKey(d);
      });

      final futures = days.map(
        (d) => _users.doc(uid).collection('daily').doc(d).get(),
      );
      final snapshots = await Future.wait(futures);

      return List.generate(7, (i) {
        final snap = snapshots[i];
        return {
          'date': days[i],
          'steps': snap.exists ? (snap.data()?['steps'] as int? ?? 0) : 0,
        };
      });
    } on FirebaseException catch (e) {
      debugPrint('getWeeklySteps error: $e');
      return List.generate(7, (i) {
        final d = DateTime.now().subtract(Duration(days: 6 - i));
        return {'date': _dateKey(d), 'steps': 0};
      });
    }
  }

  // ── Leaderboard ───────────────────────────────────────────────

  Stream<List<LeaderboardEntry>> watchStepsLeaderboard(String currentUid) {
    return _users
        .orderBy('totalSteps', descending: true)
        .limit(100)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.asMap().entries.map((entry) {
        final i = entry.key;
        final doc = entry.value;
        final data = doc.data() as Map<String, dynamic>;
        return LeaderboardEntry.fromMap(
          data,
          doc.id,
          rank: i + 1,
          isCurrentUser: doc.id == currentUid,
        );
      }).toList();
    });
  }

  Stream<List<LeaderboardEntry>> watchPoundsLeaderboard(String currentUid) {
    return _users
        .orderBy('poundsLost', descending: true)
        .limit(100)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.asMap().entries.map((entry) {
        final i = entry.key;
        final doc = entry.value;
        final data = doc.data() as Map<String, dynamic>;
        return LeaderboardEntry.fromMap(
          data,
          doc.id,
          rank: i + 1,
          isCurrentUser: doc.id == currentUid,
        );
      }).toList();
    });
  }

  // ── Admin: update participant weight ──────────────────────────

  Future<void> updateParticipantWeight({
    required String uid,
    required double startWeight,
    required double currentWeight,
  }) async {
    try {
      final poundsLost = (startWeight - currentWeight).clamp(0.0, 9999.0);
      await _users.doc(uid).update({
        'startWeight': startWeight,
        'currentWeight': currentWeight,
        'poundsLost': poundsLost,
      });
    } on FirebaseException catch (e) {
      debugPrint('updateParticipantWeight error: $e');
      throw _mapError(e);
    }
  }

  // ── Search participants ────────────────────────────────────────

  Future<List<AppUser>> searchParticipants(String query) async {
    try {
      final lower = query.toLowerCase().trim();
      final snapshot = await _users.orderBy('name').startAt([lower]).endAt(
        ['$lower'],
      ).limit(20).get();

      return snapshot.docs.map((d) => AppUser.fromFirestore(d)).toList();
    } on FirebaseException catch (e) {
      debugPrint('searchParticipants error: $e');
      throw _mapError(e);
    }
  }

  // ── Announcements ─────────────────────────────────────────────

  /// Send a new announcement. Returns the generated document ID.
  Future<String> sendAnnouncement({
    required String text,
    String? link,
    required bool isImportant,
  }) async {
    try {
      final doc = await _announcements.add({
        'text': text,
        'link': link ?? '',
        'isImportant': isImportant,
        'createdAt': FieldValue.serverTimestamp(),
      });
      return doc.id;
    } on FirebaseException catch (e) {
      debugPrint('sendAnnouncement error: $e');
      throw _mapError(e);
    }
  }

  /// Edit an existing announcement (no "edited" marker shown to users).
  Future<void> updateAnnouncement({
    required String id,
    required String text,
    String? link,
    required bool isImportant,
  }) async {
    try {
      await _announcements.doc(id).update({
        'text': text,
        'link': link ?? '',
        'isImportant': isImportant,
      });
    } on FirebaseException catch (e) {
      debugPrint('updateAnnouncement error: $e');
      throw _mapError(e);
    }
  }

  /// Delete an announcement permanently.
  Future<void> deleteAnnouncement(String id) async {
    try {
      await _announcements.doc(id).delete();
    } on FirebaseException catch (e) {
      debugPrint('deleteAnnouncement error: $e');
      throw _mapError(e);
    }
  }

  /// Real-time stream of announcements, oldest first (for admin chat view).
  Stream<QuerySnapshot> watchAnnouncementsAsc() {
    return _announcements.orderBy('createdAt', descending: false).snapshots();
  }

  /// Real-time stream of announcements, newest first (for user notification view).
  Stream<QuerySnapshot> watchAnnouncementsDesc() {
    return _announcements.orderBy('createdAt', descending: true).snapshots();
  }

  // ── Helpers ───────────────────────────────────────────────────

  String _todayKey() => _dateKey(DateTime.now());

  String _dateKey(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  String _mapError(FirebaseException e) {
    switch (e.code) {
      case 'permission-denied':
        return 'No tienes permiso para realizar esta acción.';
      case 'unavailable':
        return 'Servicio no disponible. Verifica tu conexión.';
      case 'not-found':
        return 'Documento no encontrado.';
      case 'already-exists':
        return 'Ya existe un registro con estos datos.';
      case 'deadline-exceeded':
        return 'La operación expiró. Inténtalo de nuevo.';
      default:
        return 'Error de base de datos. Inténtalo de nuevo.';
    }
  }
}
