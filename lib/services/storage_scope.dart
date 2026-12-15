class StorageScope {
  StorageScope._();

  static const String guestPrefix = 'guest';

  static String? _activeUserId;

  static String? get activeUserId => _activeUserId;
  static bool get isGuest => _activeUserId == null || _activeUserId!.isEmpty;
  static String get prefix => isGuest ? guestPrefix : 'user_$_activeUserId';

  static String key(String baseKey) => '${prefix}_$baseKey';

  static void setActiveUser(String? userId) {
    final trimmed = userId?.trim();
    _activeUserId = (trimmed == null || trimmed.isEmpty) ? null : trimmed;
  }

  static void setGuest() {
    _activeUserId = null;
  }
}
