import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import '../models/app_user.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';

enum AuthStatus { unknown, authenticated, unauthenticated, needsOnboarding }

class AppAuthProvider extends ChangeNotifier {
  final AuthService _authService;
  final FirestoreService _firestoreService;

  AuthStatus _status = AuthStatus.unknown;
  AppUser? _appUser;
  bool _isAdmin = false;
  bool _isLoading = false;
  String? _error;

  AppAuthProvider({
    required AuthService authService,
    required FirestoreService firestoreService,
  })  : _authService = authService,
        _firestoreService = firestoreService {
    _init();
  }

  AuthStatus get status => _status;
  AppUser? get appUser => _appUser;
  bool get isAdmin => _isAdmin;
  bool get isLoading => _isLoading;
  String? get error => _error;
  User? get firebaseUser => _authService.currentUser;

  void _init() {
    _authService.authStateChanges.listen(_onAuthStateChanged);
  }

  Future<void> _onAuthStateChanged(User? user) async {
    if (user == null) {
      _status = AuthStatus.unauthenticated;
      _appUser = null;
      _isAdmin = false;
      notifyListeners();
      return;
    }

    try {
      // Check admin first — admins don't need a users/ document
      final adminCheck = await _firestoreService.isAdmin(user.uid);
      if (adminCheck) {
        _isAdmin = true;
        _status = AuthStatus.authenticated;
        _appUser = AppUser(
          uid: user.uid,
          name: 'Administrador',
          email: user.email ?? '',
          createdAt: DateTime.now(),
        );
        notifyListeners();
        return;
      }

      final exists = await _firestoreService.userExists(user.uid);
      if (!exists) {
        _status = AuthStatus.needsOnboarding;
        _appUser = null;
        notifyListeners();
        return;
      }

      final appUser = await _firestoreService.getUser(user.uid);
      _appUser = appUser;
      _isAdmin = false;
      _status = AuthStatus.authenticated;
      notifyListeners();

      // Watch for real-time updates
      _firestoreService.watchUser(user.uid).listen((updatedUser) {
        if (updatedUser != null) {
          _appUser = updatedUser;
          notifyListeners();
        }
      });
    } catch (e) {
      debugPrint('_onAuthStateChanged error: $e');
      _status = AuthStatus.authenticated;
      _appUser = null;
      notifyListeners();
    }
  }

  /// Called from ProfileScreen when appUser is null but we are authenticated.
  Future<void> reloadUser() async {
    final user = _authService.currentUser;
    if (user == null) return;
    _setLoading(true);
    try {
      final exists = await _firestoreService.userExists(user.uid);
      if (!exists) {
        _status = AuthStatus.needsOnboarding;
        _appUser = null;
        notifyListeners();
        return;
      }
      final appUser = await _firestoreService.getUser(user.uid);
      _appUser = appUser;
      _isAdmin = await _firestoreService.isAdmin(user.uid);
      _status = AuthStatus.authenticated;
      _clearError();
      notifyListeners();
    } catch (e) {
      _setError('No se pudo cargar el perfil. Inténtalo de nuevo.');
    } finally {
      _setLoading(false);
    }
  }

  // ── Auth Actions ──────────────────────────────────────────────

  Future<bool> signInWithEmail(String email, String password) async {
    _setLoading(true);
    try {
      await _authService.signInWithEmail(email, password);
      _clearError();
      return true;
    } catch (e) {
      _setError(e.toString().replaceAll('Exception: ', ''));
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> signUpWithEmail(String email, String password) async {
    _setLoading(true);
    try {
      await _authService.signUpWithEmail(email, password);
      _clearError();
      return true;
    } catch (e) {
      _setError(e.toString().replaceAll('Exception: ', ''));
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> signInWithGoogle() async {
    _setLoading(true);
    try {
      await _authService.signInWithGoogle();
      _clearError();
      return true;
    } catch (e) {
      final msg = e.toString().replaceAll('Exception: ', '');
      if (!msg.contains('cancelled') && !msg.contains('cancelado')) {
        _setError(msg);
      }
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> signInWithApple() async {
    _setLoading(true);
    try {
      await _authService.signInWithApple();
      _clearError();
      return true;
    } catch (e) {
      final msg = e.toString().replaceAll('Exception: ', '');
      if (!msg.contains('cancelled') && !msg.contains('cancelado')) {
        _setError(msg);
      }
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> sendPasswordReset(String email) async {
    _setLoading(true);
    try {
      await _authService.sendPasswordResetEmail(email);
      _clearError();
      return true;
    } catch (e) {
      _setError(e.toString().replaceAll('Exception: ', ''));
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<void> signOut() async {
    _setLoading(true);
    try {
      await _authService.signOut();
      _appUser = null;
      _isAdmin = false;
      _clearError();
    } finally {
      _setLoading(false);
    }
  }

  // ── Profile completion ────────────────────────────────────────

  Future<bool> completeProfile({
    required String name,
    required String country,
    String? photoUrl,
    String participantType = 'new_participant',
  }) async {
    final user = _authService.currentUser;
    if (user == null) return false;

    _setLoading(true);
    try {
      final appUser = AppUser(
        uid: user.uid,
        name: name,
        email: user.email ?? '',
        photoUrl: photoUrl,
        country: country,
        participantType: participantType,
        createdAt: DateTime.now(),
      );
      await _firestoreService.createUser(appUser);
      _appUser = appUser;
      _status = AuthStatus.authenticated;
      _clearError();
      notifyListeners();
      return true;
    } catch (e) {
      _setError(e.toString().replaceAll('Exception: ', ''));
      return false;
    } finally {
      _setLoading(false);
    }
  }

  // ── Refresh admin status ──────────────────────────────────────

  Future<void> refreshAdminStatus() async {
    final uid = _authService.currentUser?.uid;
    if (uid == null) return;
    _isAdmin = await _firestoreService.isAdmin(uid);
    notifyListeners();
  }

  // ── Helpers ───────────────────────────────────────────────────

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  void _setError(String msg) {
    _error = msg;
    notifyListeners();
  }

  void _clearError() {
    _error = null;
  }
}
