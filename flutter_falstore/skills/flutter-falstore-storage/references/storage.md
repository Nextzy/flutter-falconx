# Storage

`package: flutter_falstore` (re-exports `flutter_secure_storage`). Platform-native secure storage: Keychain (iOS/macOS), Keystore (Android), libsecret (Linux), Credential Store (Windows), `window.localStorage` (web).

Web, per `flutter_secure_storage_web`: `write` encrypts each value with AES-GCM through WebCrypto and stores it in `window.localStorage` (`sessionStorage` when `WebOptions.useSessionStorage` is set). It does not use IndexedDB. The AES key is stored in that same storage unless `WebOptions.wrapKey` is set, so script running in your origin can read it; do not treat web storage as a vault. It needs a secure context (HTTPS or localhost) and throws `UnsupportedError` otherwise. `SecureStorage.instance` uses the default options, so it uses `localStorage` with no wrap key.

## `SecureStorage`

Singleton; every method wraps `flutter_secure_storage` with logging and throws `StorageException` on failure (except `loadSafe`, which falls back to `defaultData` instead of throwing).

```dart
class SecureStorage {
  static const SecureStorage instance;
  factory SecureStorage.testing({required FlutterSecureStorage storage}); // inject a fake for tests

  Future<void> save(String key, {required String data});
  Future<String?> load(String key);
  Future<String> loadSafe(String key, {required String defaultData}); // never throws, never returns null

  Future<void> saveJson(String key, {required Object data});
  Future<dynamic> loadJson(String key, {Object? Function(Object? key, Object? value)? reviver});
  Future<T?> loadTyped<T>(String key, {required T Function(dynamic json) fromJson});

  Future<Map<String, String>> loadAll();
  Future<bool> containsKey(String key);
  Future<void> delete({required String key});
  Future<void> deleteAll();

  Future<void> saveMultiple(Map<String, String> data);            // restores prior values when a write fails
  Future<Map<String, String>> loadMultiple(List<String> keys);    // omits keys that fail to load, does not throw
  Future<String> update(String key, {required String Function(String? current) updater});
}
```

```dart
await SecureStorage.instance.save('auth_token', data: token);
final token = await SecureStorage.instance.load('auth_token');
final theme = await SecureStorage.instance.loadSafe('theme', defaultData: 'light');

await SecureStorage.instance.saveJson('user_prefs', data: {'theme': 'dark', 'notifications': true});
final user = await SecureStorage.instance.loadTyped<User>(
  'current_user',
  fromJson: (json) => User.fromJson(json as Map<String, dynamic>),
);

await SecureStorage.instance.deleteAll(); // e.g. on logout
```

## `StorageException`

```dart
class StorageException implements Exception {
  const StorageException(String message, {String? key, Object? originalError, List<Object> rollbackErrors = const []});
  String get message;
  String? get key;
  Object? get originalError;
  List<Object> get rollbackErrors; // restore failures after a failed saveMultiple; empty otherwise
}
```

## Gotchas

- `loadSafe` swallows every error and returns `defaultData`; it never throws `StorageException`. Use `load` when you need to distinguish "not found" from "storage read failed".
- `saveMultiple` reads every key first; an unreadable entry counts as absent, so the batch overwrites it and a rollback deletes it. When a write fails it restores each key it attempted, including the one whose write threw, to its prior value, deletes keys that were absent, and rethrows the original `StorageException`. If a restore step also fails it throws `StorageException('saveMultiple rolled back partially')` with `originalError` set and `rollbackErrors` listing the failed restores; the storage may then hold a mix of old and new values.
- `SecureStorage.testing` is for tests only; production code always uses `SecureStorage.instance`.
