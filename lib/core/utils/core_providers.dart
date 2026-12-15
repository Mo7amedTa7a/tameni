import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tameni/core/utils/secure_storage_service.dart';

/// Encrypted local storage provider (overridden with in-memory store in tests).
final secureStorageProvider = Provider<SecureKeyValueStore>((ref) {
  return FlutterSecureStorageService();
});

/// Deterministic UTC clock provider (overridden in tests when needed).
final clockProvider = Provider<DateTime Function()>((ref) {
  return () => DateTime.now().toUtc();
});
