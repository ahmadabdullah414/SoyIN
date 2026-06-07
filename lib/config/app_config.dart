/// App-wide configuration constants.
/// Replace YOUR_CLOUD_NAME with your actual Cloudinary cloud name.
class AppConfig {
  // ── Cloudinary ────────────────────────────────────────────────
  /// TODO: Replace with your actual Cloudinary cloud name
  /// Found in: https://cloudinary.com/console → Dashboard → Cloud name
  static const String cloudinaryCloudName = 'dfk5vdk5g';
  static const String cloudinaryUploadPreset = 'nextify_systems';
  static const String cloudinaryFolder = 'nextify';

  static String get cloudinaryUploadUrl =>
      'https://api.cloudinary.com/v1_1/$cloudinaryCloudName/image/upload';

  // ── App ───────────────────────────────────────────────────────
  static const String appName = 'SoyIN';
  static const String appTagline = 'Reto Mundialista IN';
  static const String packageId = 'com.inu.worldcup';

  // ── Challenge goals ───────────────────────────────────────────
  static const int dailyStepGoal = 10000;
  static const int weeklyStepGoal = 70000;
  static const int monthlyStepGoal = 300000;
  static const int pointsPerStep = 1;
  static const int streakBonusPoints = 500;

  // ── App strings ───────────────────────────────────────────────
  static const String appTaglineEn = 'Reto Mundialista IN';
}
