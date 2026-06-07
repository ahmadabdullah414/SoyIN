import 'dart:async';
import 'package:flutter/foundation.dart';
import '../services/step_service.dart';
import '../services/firestore_service.dart';

class StepsProvider extends ChangeNotifier {
  final StepService _stepService;
  final FirestoreService _firestoreService;

  int _todaySteps = 0;
  int _totalSteps = 0;
  bool _hasPermission = false;
  bool _isLoading = false;
  String? _error;
  Timer? _syncTimer;
  List<Map<String, dynamic>> _weeklySteps = [];
  List<Map<String, dynamic>> _monthlySteps = [];

  StepsProvider({
    required StepService stepService,
    required FirestoreService firestoreService,
  })  : _stepService = stepService,
        _firestoreService = firestoreService;

  int get todaySteps => _todaySteps;
  int get totalSteps => _totalSteps;
  bool get hasPermission => _hasPermission;
  bool get isLoading => _isLoading;
  String? get error => _error;
  List<Map<String, dynamic>> get weeklySteps => _weeklySteps;
  List<Map<String, dynamic>> get monthlySteps => _monthlySteps;

  double get todayProgress =>
      (_todaySteps / 10000.0).clamp(0.0, 1.0);

  Future<void> init(String uid) async {
    _hasPermission = await _stepService.hasPermissions();
    await loadCachedSteps();
    if (_hasPermission) {
      await _stepService.startServiceIfAndroid();
      await syncSteps(uid);
      _startAutoSync(uid);
    }
    await loadWeeklySteps(uid);
  }

  Future<void> loadCachedSteps() async {
    _todaySteps = 0;
    _totalSteps = await _stepService.getTotalSteps();
    notifyListeners();
  }

  Future<bool> requestPermissions(String uid) async {
    _isLoading = true;
    notifyListeners();
    try {
      _hasPermission = await _stepService.requestPermissions();
      if (_hasPermission) {
        await syncSteps(uid);
        _startAutoSync(uid);
      }
      return _hasPermission;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> syncSteps(String uid) async {
    try {
      final result = await _stepService.syncAndUpdate();
      _todaySteps = result['todaySteps'] ?? 0;
      _totalSteps = result['totalSteps'] ?? 0;
      _error = null;
      notifyListeners();

      // Push to Firestore
      await _firestoreService.syncSteps(uid, _todaySteps, _totalSteps);
    } catch (e) {
      _error = e.toString().replaceAll('Exception: ', '');
      debugPrint('syncSteps error: $e');
      notifyListeners();
    }
  }

  Future<void> loadWeeklySteps(String uid) async {
    try {
      _weeklySteps = await _firestoreService.getWeeklySteps(uid);
      notifyListeners();
    } catch (e) {
      debugPrint('loadWeeklySteps error: $e');
    }
  }

  Future<void> loadMonthlySteps(String uid) async {
    try {
      _monthlySteps = await _firestoreService.getMonthlySteps(uid);
      notifyListeners();
    } catch (e) {
      debugPrint('loadMonthlySteps error: $e');
    }
  }

  void _startAutoSync(String uid) {
    _syncTimer?.cancel();
    _syncTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      syncSteps(uid);
    });
  }

  @override
  void dispose() {
    _syncTimer?.cancel();
    super.dispose();
  }
}
