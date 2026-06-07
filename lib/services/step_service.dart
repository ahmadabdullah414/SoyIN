import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:health/health.dart';

class StepService {
  static const String _kTotalSteps = 'totalSteps';
  static const String _kTodayDate = 'todayDate';
  static const String _kTodaySteps = 'todaySteps';
  static const String _kBaselineSteps = 'baselineSteps';

  // MethodChannel to our native Kotlin step counter (Android only)
  static const _channel = MethodChannel('fitness_step_channel');

  final Health _health = Health();

  bool get _isAndroid => defaultTargetPlatform == TargetPlatform.android;
  bool get _isIOS => defaultTargetPlatform == TargetPlatform.iOS;

  // ── Permissions ───────────────────────────────────────────────

  Future<bool> requestPermissions() async {
    try {
      if (_isAndroid) {
        // On Android: use native TYPE_STEP_COUNTER sensor via our Kotlin service.
        // No Google OAuth / Google Fit involved — just the system permission.
        final status = await Permission.activityRecognition.request();
        if (!status.isGranted) return false;

        // Start the background Kotlin service
        try {
          await _channel.invokeMethod('startBackgroundService');
        } catch (_) {}
        return true;
      }

      if (_isIOS) {
        // On iOS: Apple Health — native OS dialog, no Google OAuth
        await _health.configure();
        return await _health.requestAuthorization(
          [HealthDataType.STEPS],
          permissions: [HealthDataAccess.READ],
        );
      }

      return false;
    } catch (e) {
      debugPrint('StepService.requestPermissions error: $e');
      return false;
    }
  }

  Future<void> startServiceIfAndroid() async {
    if (!_isAndroid) return;
    try {
      await _channel.invokeMethod('startBackgroundService');
    } catch (_) {}
  }

  Future<bool> hasPermissions() async {
    try {
      if (_isAndroid) {
        return await Permission.activityRecognition.isGranted;
      }
      if (_isIOS) {
        await _health.configure();
        return await _health.hasPermissions([HealthDataType.STEPS]) ?? false;
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  // ── Read Steps ────────────────────────────────────────────────

  Future<int> getTodaySteps() async {
    try {
      if (_isAndroid) {
        // Read directly from the Kotlin native sensor service
        final result = await _channel.invokeMethod('getSteps');
        if (result is Map) {
          final steps = result['steps'];
          if (steps is int && steps >= 0) return steps;
          if (steps is double) return steps.toInt();
        }
        return await _getCachedTodaySteps();
      }

      if (_isIOS) {
        await _health.configure();
        final now = DateTime.now();
        final midnight = DateTime(now.year, now.month, now.day);
        final steps = await _health.getTotalStepsInInterval(midnight, now);
        if (steps != null && steps >= 0) return steps;
        return await _getCachedTodaySteps();
      }

      return _getMockSteps();
    } catch (e) {
      debugPrint('getTodaySteps error: $e');
      return await _getCachedTodaySteps();
    }
  }

  Future<int> getTotalSteps() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_kTotalSteps) ?? 0;
  }

  Future<Map<String, int>> syncAndUpdate() async {
    final prefs = await SharedPreferences.getInstance();
    final today = _dateKey(DateTime.now());
    final lastDate = prefs.getString(_kTodayDate) ?? '';
    final rawTodaySteps = await getTodaySteps();

    if (lastDate != today) {
      await prefs.setString(_kTodayDate, today);
      await prefs.setInt(_kBaselineSteps, 0);
      await prefs.setInt(_kTodaySteps, rawTodaySteps);
      final prevTotal = prefs.getInt(_kTotalSteps) ?? 0;
      final newTotal = prevTotal + rawTodaySteps;
      await prefs.setInt(_kTotalSteps, newTotal);
      return {'todaySteps': rawTodaySteps, 'totalSteps': newTotal};
    } else {
      final baseline = prefs.getInt(_kBaselineSteps) ?? 0;
      final prevTodaySteps = prefs.getInt(_kTodaySteps) ?? 0;
      final netToday = (rawTodaySteps - baseline).clamp(0, 9999999);
      await prefs.setInt(_kTodaySteps, netToday);
      final prevTotal = prefs.getInt(_kTotalSteps) ?? 0;
      final diff = netToday - prevTodaySteps;
      final newTotal = (prevTotal + diff).clamp(0, 9999999999);
      await prefs.setInt(_kTotalSteps, newTotal);
      return {'todaySteps': netToday, 'totalSteps': newTotal};
    }
  }

  // ── Helpers ───────────────────────────────────────────────────

  Future<int> _getCachedTodaySteps() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_kTodaySteps) ?? 0;
  }

  int _getMockSteps() {
    final hour = DateTime.now().hour;
    return (hour * 412).clamp(0, 9800);
  }

  String _dateKey(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}
