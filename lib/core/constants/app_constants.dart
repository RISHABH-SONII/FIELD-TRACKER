/// Application-wide constants for FieldTrack.
class AppConstants {
  AppConstants._();

  static const String appName = 'FieldTrack';
  static const String appTagline = 'Every Visit Counts.';

  // SQLite configuration
  static const String databaseName = 'field_track.db';
  static const int databaseVersion = 1;
  static const String visitsTable = 'visits';

  // Sync configuration
  static const int maxAutomaticRetryAttempts = 5;
  static const Duration baseRetryDelay = Duration(seconds: 2);
  static const Duration periodicSyncInterval = Duration(seconds: 45);
}
