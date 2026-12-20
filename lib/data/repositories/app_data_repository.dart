/// Persistence contract for the app's local key/value data.
/// Feature and presentation code never talks to SQLite directly.
abstract interface class AppDataRepository {
  Future<Map<String, String>> readAll();

  Future<void> writeAll(Map<String, String> values);

  /// Removes all locally persisted app data.
  Future<void> clearAll();
}
